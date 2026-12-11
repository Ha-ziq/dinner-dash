class CheckoutsController < ApplicationController
  # A guest is sent to log in. Devise remembers /checkout/new and brings them back after login.
  before_action :authenticate_user!
  before_action :redirect_unless_email_confirmed
  before_action :redirect_unless_cart_can_be_ordered

  def new
    @order = Order.new(fulfillment_type: :delivery, customer_name: current_user.name)
  end

  def create
    result = Orders::PlaceOrder.call(user: current_user, cart: current_cart, params: order_params)
    if result.success?
      redirect_to order_path(result.order), notice: "Your order is placed. Order #{result.order.order_number}.",
        status: :see_other
    elsif result.order
      @order = result.order
      render :new, status: :unprocessable_content
    else
      # The cart changed after the page loaded, for example by a second "Place order" click.
      redirect_to cart_path, alert: result.errors.to_sentence, status: :see_other
    end
  end

  private

  # Unconfirmed users may browse and fill a cart, but ordering waits for the email link.
  def redirect_unless_email_confirmed
    return if current_user.confirmed?

    redirect_to cart_path, alert: Orders::PlaceOrder::UNCONFIRMED_EMAIL, status: :see_other
  end

  def redirect_unless_cart_can_be_ordered
    problem = current_cart.checkout_problem
    redirect_to cart_path, alert: problem, status: :see_other if problem
  end

  def order_params
    params.expect(order: Order::CHECKOUT_FIELDS)
  end
end
