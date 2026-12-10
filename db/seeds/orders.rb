# Demo orders for the sample customer, one or more in every status and spread over the last week,
# so "My orders", the admin order list and the dashboard have something to show. Development only.
# It runs once: when the sample customer already has orders, nothing is added.
customer = User.find_by(email: "customer@dinnerdash.test")

if Rails.env.development? && customer && customer.orders.none?
  demo_orders = [
    { placed_ago: 6.days + 2.hours, status: :completed, fulfillment_type: :delivery,
      items: { "Margherita Pizza" => 2, "Fresh Lemonade" => 2 } },
    { placed_ago: 4.days + 5.hours, status: :completed, fulfillment_type: :pickup,
      items: { "Beef Burger" => 1, "French Fries" => 1, "Iced Tea" => 1 } },
    { placed_ago: 3.days + 1.hour, status: :cancelled, fulfillment_type: :delivery,
      items: { "Roast Chicken" => 1, "House Salad" => 1 } },
    { placed_ago: 1.day + 3.hours, status: :completed, fulfillment_type: :delivery,
      items: { "Spaghetti Carbonara" => 2, "Garlic Bread" => 1 } },
    { placed_ago: 90.minutes, status: :completed, fulfillment_type: :pickup,
      items: { "Grilled Salmon" => 1, "Lemon Tart" => 1 } },
    { placed_ago: 35.minutes, status: :preparing, fulfillment_type: :delivery,
      items: { "Pepperoni Pizza" => 1, "Chicken Wings" => 1 } },
    { placed_ago: 10.minutes, status: :ordered, fulfillment_type: :pickup,
      items: { "Pancake Stack" => 2, "House Coffee" => 2 } }
  ]
  menu_items = Item.where(name: demo_orders.flat_map { |demo| demo[:items].keys }).index_by(&:name)

  demo_orders.each do |demo|
    placed_at = Time.current - demo[:placed_ago]
    # Pickup orders drop the address in Order#clear_address.
    order = customer.orders.new(status: demo[:status], fulfillment_type: demo[:fulfillment_type], placed_at:,
      customer_name: customer.name, phone: "555 010 2030", address_line1: "12 Market Street", city: "Springfield")

    # Same snapshot and totals as Orders::PlaceOrder, written out because these orders are back-dated.
    demo[:items].each do |name, quantity|
      item = menu_items.fetch(name)
      order.order_items.build(item:, item_name: item.name, unit_price_cents: item.price_cents, quantity:,
        line_total_cents: item.price_cents * quantity)
    end
    subtotal = order.order_items.sum(&:line_total_cents)
    fee = Order.delivery_fee_cents_for(order.fulfillment_type)
    order.assign_attributes(subtotal_cents: subtotal, delivery_fee_cents: fee, total_cents: subtotal + fee)

    # The times each status was reached, in the order the kitchen would reach them.
    order.preparing_at = placed_at + 5.minutes if order.preparing? || order.completed?
    order.completed_at = placed_at + 30.minutes if order.completed?
    order.cancelled_at = placed_at + 3.minutes if order.cancelled?
    order.save!
  end
end
