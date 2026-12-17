# Cart lines are throwaway data, so deleting a cart now deletes its lines in the database
# (ON DELETE CASCADE). The stale guest cart purge can then delete carts in batches instead of
# destroying them one by one. Order tables keep their restricting foreign keys.
class CascadeCartItemsOnCartDelete < ActiveRecord::Migration[8.1]
  def up
    remove_foreign_key :cart_items, :carts
    add_foreign_key :cart_items, :carts, on_delete: :cascade
  end

  def down
    remove_foreign_key :cart_items, :carts
    add_foreign_key :cart_items, :carts
  end
end
