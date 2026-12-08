class MenuController < ApplicationController
  include Pagy::Method

  ITEMS_PER_PAGE = 12
  SEARCH_MAX_LENGTH = 60

  def index
    @categories = Category.active.with_visible_items.ordered
    @category_slug = params[:category].to_s.presence
    @category = @categories.find_by(slug: @category_slug) if @category_slug
    @query = params[:q].to_s.strip.first(SEARCH_MAX_LENGTH)
    @sort = Item::MENU_SORT_ORDERS.key?(params[:sort]) ? params[:sort] : "name"
    @pagy, @items = pagy(:offset, menu_items, limit: ITEMS_PER_PAGE)
  end

  private

  def menu_items
    # An unknown or hidden category shows the empty state instead of the full menu.
    return Item.none if @category_slug && @category.nil?

    Item.on_menu.in_category(@category&.id).search(@query).sorted_for_menu(@sort).with_attached_image
  end
end
