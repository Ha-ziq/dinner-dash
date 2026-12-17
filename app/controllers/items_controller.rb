class ItemsController < ApplicationController
  RELATED_ITEMS_LIMIT = 4

  def show
    # Retired items and items with no active category raise RecordNotFound, which renders the 404 page.
    @item = Item.on_menu.includes(:categories).with_image.find(params[:id])
    @menu_categories = @item.menu_categories
    @related_items = Item.on_menu.in_category(@menu_categories.map(&:id)).where.not(id: @item.id)
      .sorted_for_menu("name").with_image.limit(RELATED_ITEMS_LIMIT)
  end
end
