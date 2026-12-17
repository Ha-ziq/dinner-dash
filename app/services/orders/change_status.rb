module Orders
  # The one place where an order changes status. It checks the transition table in Order
  # and who is asking, then saves the new status and the time it happened.
  class ChangeStatus
    Result = Data.define(:order, :error) do
      def success?
        error.nil?
      end
    end

    def self.call(order:, to:, actor:)
      new(order:, to:, actor:).call
    end

    def initialize(order:, to:, actor:)
      @order = order
      @to = to.to_s
      @actor = actor
    end

    def call
      error = nil
      # with_lock reloads the row and locks it. A customer cancel and an admin change on the
      # same order then run one after the other, and the check below sees the latest status.
      @order.with_lock do
        error = problem
        @order.update!(status: @to, Order::STATUS_TIMESTAMPS.fetch(@to) => Time.current) unless error
      end
      # Queued only once every open transaction has committed, so a rollback (even of an outer
      # transaction this service was called inside) never sends an email. One email per change.
      unless error
        ActiveRecord.after_all_transactions_commit do
          Orders::SendEmail.call(:status_changed, @order, @to, changed_by)
        end
      end
      Result.new(order: @order, error:)
    end

    private

    # Words for the email: the customer cancelling their own order, or the restaurant (an admin).
    def changed_by
      @actor.admin? ? "restaurant" : "customer"
    end

    def problem
      return "Unknown order status." unless Order.statuses.key?(@to)
      unless @order.can_transition_to?(@to)
        return "An order that is #{@order.status.humanize.downcase} cannot be changed to #{@to.humanize.downcase}."
      end

      actor_problem
    end

    # Admins may make any allowed change. Customers may only cancel their own order while it is ordered.
    def actor_problem
      return if @actor&.admin?
      return "You are not allowed to change this order." unless @actor && @order.user_id == @actor.id && @to == "cancelled"

      "This order can no longer be cancelled. Please contact the restaurant." unless @order.ordered?
    end
  end
end
