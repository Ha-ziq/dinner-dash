module Admin
  module Orders
    # An admin moving an order through the kitchen updates the order's status.
    # Which moves are allowed is decided by Orders::ChangeStatus, the one place a status changes.
    class StatusesController < Admin::BaseController
      before_action :set_order

      # PATCH /admin/orders/:order_id/status
      def update
        authorize @order, :update_status?
        # ::Orders is the service namespace. Inside Admin::Orders a plain Orders would mean this module.
        result = ::Orders::ChangeStatus.call(order: @order, to: params[:status].to_s, actor: current_user)
        @message_type = result.success? ? "notice" : "alert"
        @message = result.success? ? "Order #{@order.order_number} is now #{@order.status.humanize.downcase}." : result.error
        @status_counts = policy_scope(Order).count_by_status

        respond_to do |format|
          format.turbo_stream { render status: result.success? ? :ok : :unprocessable_content }
          format.html do
            redirect_back_or_to admin_order_path(@order), flash: { @message_type => @message }, status: :see_other,
              allow_other_host: false
          end
        end
      end

      private

      def set_order
        @order = policy_scope(Order).find(params[:order_id])
      end
    end
  end
end
