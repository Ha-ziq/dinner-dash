# Emails to a customer about their order. The order services queue them with deliver_later.
# deliver_later stores only the order's id (a GlobalID), and the background job loads the
# order again from the database when it builds the email, so it never uses a stale object.
class OrderMailer < ApplicationMailer
  helper :ui, :orders, :order_mailer

  # The words used in the status email's subject and heading.
  STATUS_TEXTS = {
    "preparing" => "being prepared",
    "completed" => "completed",
    "cancelled" => "cancelled"
  }.freeze

  def confirmation(order)
    @order = order
    mail to: order.user.email, subject: "Your order #{order.order_number} is placed"
  end

  # The new status and who made the change ("customer" or "restaurant") are passed in, not read
  # from the order. The order has no "cancelled by" column, and if it moves on again before the
  # job runs, this email still describes the change it was sent for.
  def status_changed(order, status, changed_by)
    @order = order
    @status = status.to_s
    @status_text = STATUS_TEXTS.fetch(@status)
    @changed_by = changed_by
    mail to: order.user.email, subject: "Order #{order.order_number}: #{@status_text}"
  end
end
