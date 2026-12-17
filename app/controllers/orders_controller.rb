class OrdersController < ApplicationController
  include Pagy::Method

  ORDERS_PER_PAGE = 10

  before_action :authenticate_user!
  before_action :set_order, only: [ :show ]
  after_action :verify_authorized

  def index
    authorize Order
    @pagy, @orders = pagy(:offset, current_user.orders.recent.includes(:order_items), limit: ORDERS_PER_PAGE)
  end

  def show
    authorize @order
  end

  private

  # Customer pages always load through current_user.orders, so another user's order gives a 404,
  # even for an admin (admins manage every order from the admin area).
  def set_order
    @order = current_user.orders.find(params[:id])
  end
end
