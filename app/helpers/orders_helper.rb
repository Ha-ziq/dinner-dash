module OrdersHelper
  # state is :done, :current or :upcoming.
  TimelineStep = Data.define(:label, :time, :state)

  CANCEL_BLOCKED_REASONS = {
    "preparing" => "This order is already being prepared. Please contact the restaurant to cancel.",
    "completed" => "This order is completed, so it can no longer be cancelled."
  }.freeze

  # Ordered, Preparing, then Completed or Cancelled. A cancelled order skips Preparing if it never got there.
  def order_timeline_steps(order)
    statuses = [ "ordered", "preparing", order.cancelled? ? "cancelled" : "completed" ]
    statuses.filter_map do |status|
      time = order.public_send(Order::STATUS_TIMESTAMPS.fetch(status))
      next if status == "preparing" && order.cancelled? && time.nil?

      TimelineStep.new(label: status.humanize, time:, state: timeline_state(order, status, time))
    end
  end

  def cancel_blocked_reason(order)
    CANCEL_BLOCKED_REASONS[order.status]
  end

  # The delivery address on separate lines. safe_join escapes every part.
  def order_address(order)
    safe_join(order_address_lines(order), tag.br)
  end

  # The address as plain lines, also used by the text version of the order emails.
  def order_address_lines(order)
    city_line = [ order.city, order.postal_code ].compact.join(" ")
    [ order.address_line1, order.address_line2, city_line ].compact_blank
  end

  private

  def timeline_state(order, status, time)
    return :current if order.status == status

    time ? :done : :upcoming
  end
end
