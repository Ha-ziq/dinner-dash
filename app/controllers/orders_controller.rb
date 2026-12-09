class OrdersController < ApplicationController
  before_action :authenticate_user!

  def show
    # Scoped to the current user, so another customer's order gives a 404.
    @order = current_user.orders.find(params[:id])
  end
end
