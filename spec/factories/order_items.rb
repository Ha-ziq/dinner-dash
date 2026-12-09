FactoryBot.define do
  factory :order_item do
    order { association :order, :with_items }
    # Created, so the item's price_cents is already set when the snapshot below reads it.
    item { association :item, strategy: :create }
    item_name { item.name }
    unit_price_cents { item.price_cents }
    quantity { 1 }
    line_total_cents { unit_price_cents * quantity }
  end
end
