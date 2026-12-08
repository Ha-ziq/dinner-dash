class ItemsController < ApplicationController
  RELATED_ITEMS_LIMIT = 4

  def show
    # Retired items and items in inactive categories raise RecordNotFound, which renders the 404 page.
    @item = Item.on_menu.includes(:category).with_attached_image.find(params[:id])
    @related_items = Item.on_menu.where(category_id: @item.category_id).where.not(id: @item.id)
      .sorted_for_menu("name").with_attached_image.limit(RELATED_ITEMS_LIMIT)
  end
end
