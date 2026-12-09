class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.references :user, null: false, foreign_key: true
      t.string :order_number, null: false, index: { unique: true }
      t.integer :status, null: false, default: 0, index: true
      t.integer :fulfillment_type, null: false
      t.string :customer_name, null: false
      t.string :phone, null: false
      t.string :address_line1
      t.string :address_line2
      t.string :city
      t.string :postal_code
      t.text :notes
      t.integer :subtotal_cents, null: false
      t.integer :delivery_fee_cents, null: false
      t.integer :total_cents, null: false
      t.datetime :placed_at, null: false, index: true
      t.datetime :preparing_at
      t.datetime :completed_at
      t.datetime :cancelled_at
      t.timestamps
    end

    add_check_constraint :orders, "status = ANY (ARRAY[0, 1, 2, 3])", name: "orders_status_valid"
    add_check_constraint :orders, "fulfillment_type = ANY (ARRAY[0, 1])", name: "orders_fulfillment_type_valid"
    add_check_constraint :orders, "subtotal_cents >= 0 AND delivery_fee_cents >= 0", name: "orders_amounts_nonnegative"
    add_check_constraint :orders, "total_cents = subtotal_cents + delivery_fee_cents", name: "orders_total_consistent"
  end
end
