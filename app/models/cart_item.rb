class CartItem < ApplicationRecord
  MAX_QUANTITY = Rails.configuration.x.dinner_dash.max_quantity_per_line

  # touch keeps the cart's updated_at fresh, which the stale guest cart cleanup relies on.
  belongs_to :cart, touch: true, inverse_of: :cart_items
  belongs_to :item

  validates :quantity, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: MAX_QUANTITY }
  validates :item_id, uniqueness: { scope: :cart_id }
  # A problem line can stay in the cart, but it can never be added or changed.
  validate :item_is_purchasable
  validate :cart_has_room, on: :create

  # Adding more of an item that is already in the cart stops at the maximum.
  # A bad amount is passed through unchanged so validation reports it.
  def quantity_after_adding(amount)
    amount = Integer(amount.to_s, 10, exception: false)
    return amount if amount.nil? || amount < 1

    [ quantity + amount, MAX_QUANTITY ].min
  end

  # The cart always shows the current menu price.
  def line_total_cents
    quantity * item.price_cents
  end

  def purchasable?
    item.purchasable?
  end

  private

  def item_is_purchasable
    return if item.nil? || item.purchasable?

    errors.add(:base, item.unavailable? ? "This item is sold out." : "This item is no longer on the menu.")
  end

  def cart_has_room
    return if cart.nil? || cart.cart_items.count < Cart::MAX_LINES

    errors.add(:base, "Your cart is full. Remove an item before adding a new one.")
  end
end
