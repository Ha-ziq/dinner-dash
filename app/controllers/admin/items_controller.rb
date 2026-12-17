module Admin
  class ItemsController < BaseController
    include Pagy::Method

    before_action :set_item, only: [ :edit, :update, :retire, :restore ]

    def index
      authorize Item
      @categories = policy_scope(Category).ordered
      items = policy_scope(Item).includes(:categories).with_image.order(:name)
      items = items.search(params[:search])
      items = items.in_category(params[:category_id])
      items = filter_status(items)
      @pagy, @items = pagy(:offset, items, limit: 20)
    end

    def new
      @item = Item.new
      authorize @item
      load_categories
    end

    def create
      @item = Item.new(item_params.except(:remove_image))
      authorize @item

      if @item.save
        redirect_to admin_items_path, notice: "Item created.", status: :see_other
      else
        load_categories
        render :new, status: :unprocessable_content
      end
    end

    def edit
      authorize @item
      load_categories
    end

    def update
      authorize @item
      attributes = item_params
      remove_image = attributes.delete(:remove_image) == "1"

      if @item.update(attributes)
        @item.image.purge if remove_image
        redirect_to admin_items_path, notice: "Item updated.", status: :see_other
      else
        load_categories
        render :edit, status: :unprocessable_content
      end
    end

    def retire
      authorize @item
      @item.update!(status: :retired)
      # Back to the list the admin came from, so search, filters and page stay as they were.
      redirect_back_or_to admin_items_path, notice: "Item retired.", status: :see_other
    end

    def restore
      authorize @item
      @item.update!(status: :available)
      redirect_back_or_to admin_items_path, notice: "Item restored.", status: :see_other
    end

    private

    def set_item
      @item = Item.find(params[:id])
    end

    def item_params
      params.expect(item: [ :name, :description, :price, :status, :image, :remove_image, { category_ids: [] } ])
    end

    # "all" shows every item, a real status filters by it, and anything else hides retired items.
    def filter_status(items)
      status = params[:status].to_s
      return items if status == "all"
      return items.where(status:) if Item.statuses.key?(status)

      items.visible
    end

    # Active categories to choose from, plus any inactive ones the item is already in. Leaving those
    # out would drop them from the item without the admin ever unticking them.
    def load_categories
      @categories = Category.active.or(Category.where(id: @item.category_ids)).ordered
    end
  end
end
