module Admin
  module OrdersHelper
    STATUS_ACTION_LABELS = {
      "preparing" => "Start preparing", "completed" => "Mark completed", "cancelled" => "Cancel order"
    }.freeze

    EMPTY_LIST_MESSAGES = {
      "ordered" => "No orders are waiting to start.",
      "preparing" => "No orders are being prepared.",
      "completed" => "No completed orders yet.",
      "cancelled" => "No cancelled orders."
    }.freeze

    LIST_FILTER_KEYS = %w[status q page].freeze

    def order_status_action_label(status)
      STATUS_ACTION_LABELS.fetch(status)
    end

    # The next step in the normal flow: ordered -> preparing -> completed.
    # Cancelling needs a confirm step, so it is only offered on the order page.
    def quick_action_status(order)
      order.next_statuses.excluding("cancelled").first
    end

    def admin_orders_empty_message(status)
      EMPTY_LIST_MESSAGES.fetch(status, "No orders yet.")
    end

    # The list's tab, search and page, carried to the order page so "Back to orders" returns to the same list.
    def order_list_filters
      request.query_parameters.slice(*LIST_FILTER_KEYS).compact_blank
    end
  end
end
