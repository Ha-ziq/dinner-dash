module Carts
  # Moves the lines of a guest cart into the user's cart after they log in or sign up.
  class MergeGuestCart
    Result = Data.define(:cart, :errors) do
      def success?
        errors.empty?
      end
    end

    def self.call(user:, token:)
      new(user:, token:).call
    end

    def initialize(user:, token:)
      @user = user
      @token = token
    end

    def call
      cart = ActiveRecord::Base.transaction { merge }
      Result.new(cart:, errors: [])
    rescue ActiveRecord::RecordInvalid => error
      Result.new(cart: nil, errors: error.record.errors.full_messages)
    end

    private

    # The guest cart row is locked, so a second request at the same moment waits,
    # then finds the cart already gone and never adds the lines twice.
    def merge
      guest_cart = Cart.lock.find_by(token: @token, user_id: nil)
      return Cart.find_by(user: @user) if guest_cart.nil?

      user_cart = Cart.find_or_create_by!(user: @user)
      guest_cart.purchasable_lines.each { |line| add_line(user_cart, line) }
      guest_cart.destroy!
      user_cart
    end

    # add_item sums quantities and caps them at the maximum per line.
    def add_line(user_cart, guest_line)
      line = user_cart.add_item(guest_line.item, guest_line.quantity)
      raise ActiveRecord::RecordInvalid, line if line.errors.any?
    end
  end
end
