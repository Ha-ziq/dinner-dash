class CreateOrderItems < ActiveRecord::Migration[8.1]
  def change
    create_table :order_items do |t|
      t.references :order, null: false, foreign_key: true
      # restrict: an item that appears in an order can never be deleted from the database.
      t.references :item, null: false, foreign_key: { on_delete: :restrict }
      t.string :item_name, null: false
      t.integer :unit_price_cents, null: false
      t.integer :quantity, null: false
      t.integer :line_total_cents, null: false
      t.timestamps
    end

    add_check_constraint :order_items, "unit_price_cents > 0", name: "order_items_unit_price_positive"
    add_check_constraint :order_items, "quantity > 0", name: "order_items_quantity_positive"
    add_check_constraint :order_items, "line_total_cents = unit_price_cents * quantity", name: "order_items_line_total_consistent"
  end
end
