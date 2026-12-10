class AddCompletedAtIndexToOrders < ActiveRecord::Migration[8.1]
  # The dashboard counts sales by the day an order was completed.
  def change
    add_index :orders, :completed_at
  end
end
