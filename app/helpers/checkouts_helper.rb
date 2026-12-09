module CheckoutsHelper
  # The formatted fee and total for one fulfillment choice. The checkout page renders both choices
  # so fulfillment_toggle can swap them without asking the server. The server recomputes on submit.
  def checkout_amounts(cart, fulfillment_type)
    fee = Order.delivery_fee_cents_for(fulfillment_type)
    { fee: fee.zero? ? "Free" : format_price(fee), total: format_price(cart.subtotal_cents + fee) }
  end
end
