module Admin
  class CategoriesController < BaseController
    before_action :set_category, only: [ :edit, :update, :destroy ]

    def index
      authorize Category
      @categories = policy_scope(Category).ordered
      @item_counts = Category.left_joins(:items).group(:id).count
    end

    def new
      @category = Category.new
      authorize @category
    end

    def create
      @category = Category.new(category_params)
      authorize @category

      if @category.save
        redirect_to admin_categories_path, notice: "Category created.", status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
      authorize @category
    end

    def update
      authorize @category

      if @category.update(category_params)
        redirect_to admin_categories_path, notice: "Category updated.", status: :see_other
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      authorize @category

      if @category.destroy
        redirect_to admin_categories_path, notice: "Category deleted.", status: :see_other
      else
        redirect_to admin_categories_path, alert: "This category has items. Deactivate it instead.", status: :see_other
      end
    end

    private

    def set_category
      @category = Category.find(params[:id])
    end

    def category_params
      params.require(:category).permit(:name, :description, :position, :active)
    end
  end
end
