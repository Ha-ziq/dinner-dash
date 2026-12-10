# Order validates the address for delivery orders. This makes PostgreSQL enforce it too,
# so a delivery order can never be saved without somewhere to deliver it.
class AddDeliveryAddressCheckToOrders < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :orders,
      "fulfillment_type <> 0 OR (address_line1 IS NOT NULL AND city IS NOT NULL)",
      name: "orders_delivery_address_present"
  end
end
