FactoryBot.define do
  # Without items an order is only useful with `build` (an order needs at least one item to save).
  # Use the :with_items trait to create one.
  factory :order do
    user
    fulfillment_type { :delivery }
    customer_name { "Taylor Customer" }
    phone { "+1 555 010 2030" }
    address_line1 { "12 Market Street" }
    city { "Springfield" }
    postal_code { "12345" }
    subtotal_cents { 0 }
    delivery_fee_cents { Order.delivery_fee_cents_for(fulfillment_type) }
    total_cents { subtotal_cents + delivery_fee_cents }
    placed_at { Time.current }
    status { :ordered }
    # Each status gets its time, starting at placed_at, so the order passes the status time checks
    # (OrderStatusTimes and the orders CHECK constraints). Override placed_at to move them all.
    preparing_at { placed_at if status.to_s.in?(%w[preparing completed]) }
    completed_at { preparing_at if status.to_s == "completed" }
    cancelled_at { placed_at if status.to_s == "cancelled" }

    trait :delivery do
      fulfillment_type { :delivery }
    end

    trait :pickup do
      fulfillment_type { :pickup }
      address_line1 { nil }
      city { nil }
      postal_code { nil }
    end

    trait :preparing do
      status { :preparing }
    end

    trait :completed do
      status { :completed }
    end

    trait :cancelled do
      status { :cancelled }
    end

    trait :with_items do
      transient do
        items_count { 2 }
      end

      after(:build) do |order, context|
        order.order_items = FactoryBot.build_list(:order_item, context.items_count, order:)
        order.subtotal_cents = order.order_items.sum(&:line_total_cents)
        order.total_cents = order.subtotal_cents + order.delivery_fee_cents
      end
    end
  end
end
