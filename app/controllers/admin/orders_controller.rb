module Admin
  class OrdersController < BaseController
    include Pagy::Method

    ORDERS_PER_PAGE = 20
    SEARCH_MAX_LENGTH = 60

    before_action :set_order, only: [ :show ]

    def index
      authorize Order
      @status = params[:status].to_s.presence_in(Order.statuses.keys)
      @query = params[:q].to_s.strip.first(SEARCH_MAX_LENGTH)
      @status_counts = policy_scope(Order).count_by_status
      orders = policy_scope(Order).with_status(@status).search(@query).includes(:user).recent
      @pagy, @orders = pagy(:offset, orders, limit: ORDERS_PER_PAGE)
      @item_counts = Order.item_counts_for(@orders)
    end

    def show
      authorize @order
    end

    private

    def set_order
      @order = policy_scope(Order).find(params[:id])
    end
  end
end
