module Orders
  # Turns the customer's cart into an order. Everything happens in one transaction:
  # if any step fails, no order is saved and the cart stays as it was.
  class PlaceOrder
    Result = Data.define(:order, :errors) do
      def success?
        errors.empty?
      end
    end

    # Raised when the cart is empty or has a line that cannot be ordered.
    class CartNotReady < StandardError; end

    UNCONFIRMED_EMAIL = "Please confirm your email before placing an order. We sent you a link.".freeze

    def self.call(user:, cart:, params:)
      new(user:, cart:, params:).call
    end

    def initialize(user:, cart:, params:)
      @user = user
      @cart = cart
      # Only the customer's own fields are used. Totals or a status in the params are ignored.
      @attributes = params.to_h.symbolize_keys.slice(*Order::CHECKOUT_FIELDS)
    end

    def call
      # Checked here too, not only in the controller, so no path can place an order for an
      # email address nobody has proved they own.
      return Result.new(order: nil, errors: [ UNCONFIRMED_EMAIL ]) unless @user.confirmed?

      order = ActiveRecord::Base.transaction { place }
      # Queued only once every open transaction has committed, so the email never describes an
      # order that was rolled back (even by an outer transaction this service was called inside).
      ActiveRecord.after_all_transactions_commit { Orders::SendEmail.call(:confirmation, order) }
      Result.new(order:, errors: [])
    rescue CartNotReady => error
      Result.new(order: nil, errors: [ error.message ])
    rescue ActiveRecord::RecordInvalid => error
      Result.new(order: @order, errors: error.record.errors.full_messages)
    end

    private

    def place
      lock_and_check_cart!
      @order = build_order(@cart.lines)
      @order.save!
      @cart.clear!
      @order
    end

    # The cart row lock makes a second "Place order" request wait until the first one is done.
    # By then the cart is empty, so the second request fails instead of creating a second order.
    # The lines are read again after the lock, so prices and availability are the current ones.
    def lock_and_check_cart!
      raise CartNotReady, @cart.checkout_problem unless @cart.persisted?

      @cart.lock!
      @cart.reload_lines
      problem = @cart.checkout_problem
      raise CartNotReady, problem if problem
    end

    def build_order(lines)
      order = Order.new(user: @user, **@attributes)
      lines.each { |line| order.order_items << OrderItem.snapshot_of(line) }
      subtotal = order.order_items.sum(&:line_total_cents)
      fee = Order.delivery_fee_cents_for(order.fulfillment_type)
      order.assign_attributes(subtotal_cents: subtotal, delivery_fee_cents: fee, total_cents: subtotal + fee,
        placed_at: Time.current)
      order
    end
  end
end
