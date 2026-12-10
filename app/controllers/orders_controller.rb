class OrdersController < ApplicationController
  include Pagy::Method

  ORDERS_PER_PAGE = 10

  before_action :authenticate_user!
  before_action :set_order, only: [ :show, :cancel ]
  after_action :verify_authorized

  def index
    authorize Order
    @pagy, @orders = pagy(:offset, current_user.orders.recent.includes(:order_items), limit: ORDERS_PER_PAGE)
  end

  def show
    authorize @order
  end

  def cancel
    authorize @order
    result = Orders::ChangeStatus.call(order: @order, to: :cancelled, actor: current_user)

    if result.success?
      redirect_to order_path(@order), notice: "Your order is cancelled.", status: :see_other
    else
      redirect_to order_path(@order), alert: result.error, status: :see_other
    end
  end

  private

  # Customer pages always load through current_user.orders, so another user's order gives a 404,
  # even for an admin (admins manage every order from the admin area).
  def set_order
    @order = current_user.orders.find(params[:id])
  end
end
