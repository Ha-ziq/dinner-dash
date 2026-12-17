# Ties each order status to its time columns, so a bad write cannot leave, for example, a completed
# order without completed_at (the dashboard counts revenue by status AND completed_at).
# Status values: 0 ordered, 1 preparing, 2 completed, 3 cancelled.
# OrderStatusTimes (app/models/concerns) holds the same rules in Rails for readable errors.
class AddStatusTimeChecksToOrders < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :orders, "(status = 2) = (completed_at IS NOT NULL)",
      name: "orders_completed_at_matches_status"
    add_check_constraint :orders, "(status = 3) = (cancelled_at IS NOT NULL)",
      name: "orders_cancelled_at_matches_status"
    # Cancelled orders may or may not have been prepared first.
    add_check_constraint :orders,
      "(status = 0 AND preparing_at IS NULL) OR (status IN (1, 2) AND preparing_at IS NOT NULL) OR status = 3",
      name: "orders_preparing_at_matches_status"
    add_check_constraint :orders,
      "(preparing_at IS NULL OR preparing_at >= placed_at) " \
      "AND (completed_at IS NULL OR completed_at >= preparing_at) " \
      "AND (cancelled_at IS NULL OR cancelled_at >= COALESCE(preparing_at, placed_at))",
      name: "orders_status_times_in_order"
  end
end
