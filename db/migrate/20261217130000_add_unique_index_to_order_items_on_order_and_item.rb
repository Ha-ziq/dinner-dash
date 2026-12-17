# One line per item in an order, like cart_items (the quantity holds the count). The composite index
# also serves lookups by order_id alone, so the old single-column index is dropped as a duplicate.
class AddUniqueIndexToOrderItemsOnOrderAndItem < ActiveRecord::Migration[8.1]
  def change
    add_index :order_items, [ :order_id, :item_id ], unique: true
    remove_index :order_items, :order_id, name: "index_order_items_on_order_id"
  end
end
