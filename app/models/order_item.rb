# One line of a placed order. Name and price are copied from the item when the order is placed,
# so later menu changes never change an old order.
class OrderItem < ApplicationRecord
  belongs_to :order, inverse_of: :order_items
  belongs_to :item

  validates :item_name, presence: true
  validates :unit_price_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :line_total_cents, numericality: { only_integer: true }
  validate :line_total_matches_price

  def self.snapshot_of(cart_line)
    item = cart_line.item
    new(item:, item_name: item.name, unit_price_cents: item.price_cents, quantity: cart_line.quantity,
      line_total_cents: cart_line.line_total_cents)
  end

  private

  def line_total_matches_price
    return if [ unit_price_cents, quantity, line_total_cents ].any?(&:nil?)
    return if line_total_cents == unit_price_cents * quantity

    errors.add(:line_total_cents, "must equal the unit price times the quantity")
  end
end
