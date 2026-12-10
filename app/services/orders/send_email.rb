module Orders
  # Queues one order email. The services call it after their transaction has committed.
  # An email problem must never undo or break an order, so any error is logged and the
  # order carries on. That is why this rescues StandardError instead of a specific error:
  # queueing can fail in many ways (queue database down, a bug in the mailer arguments).
  class SendEmail
    def self.call(email, order, *arguments)
      OrderMailer.public_send(email, order, *arguments).deliver_later
      true
    rescue StandardError => error
      # The order id only: no email address or other personal data in the log.
      Rails.logger.error("[Orders::SendEmail] #{email} email for order #{order.id} not queued: #{error.class}: #{error.message}")
      false
    end
  end
end
