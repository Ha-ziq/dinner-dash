module Orders
  # A customer cancelling their own order creates its cancellation.
  class CancellationsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_order
    after_action :verify_authorized

    # POST /orders/:order_id/cancellation
    def create
      authorize @order, :cancel?
      result = Orders::ChangeStatus.call(order: @order, to: :cancelled, actor: current_user)

      if result.success?
        redirect_to order_path(@order), notice: "Your order is cancelled.", status: :see_other
      else
        redirect_to order_path(@order), alert: result.error, status: :see_other
      end
    end

    private

    # Loaded through current_user.orders, so another user's order gives a 404, even for an admin
    # (admins cancel from the admin area).
    def set_order
      @order = current_user.orders.find(params[:order_id])
    end
  end
end
