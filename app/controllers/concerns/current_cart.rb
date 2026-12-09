# Finds the visitor's cart: the user's cart when logged in, otherwise the guest cart
# whose token is stored in the session.
module CurrentCart
  extend ActiveSupport::Concern

  included do
    before_action :merge_guest_cart, if: :guest_cart_waiting_for_merge?
    helper_method :current_cart
  end

  private

  # Page views never create a cart row. Without a saved cart this returns an unsaved one,
  # which counts as empty and is saved together with its first line.
  def current_cart
    @current_cart ||= saved_cart || unsaved_cart
  end

  def saved_cart
    if user_signed_in?
      current_user.cart
    elsif session[:cart_token].present?
      Cart.find_by(token: session[:cart_token].to_s, user_id: nil)
    end
  end

  def unsaved_cart
    user_signed_in? ? Cart.new(user: current_user) : Cart.new(token: SecureRandom.hex(16))
  end

  # Called after a successful add, when a new guest cart may just have been saved.
  def remember_guest_cart
    session[:cart_token] = current_cart.token unless user_signed_in?
  end

  def guest_cart_waiting_for_merge?
    user_signed_in? && session[:cart_token].present?
  end

  def merge_guest_cart
    result = Carts::MergeGuestCart.call(user: current_user, token: session.delete(:cart_token).to_s)
    return if result.success?

    Rails.logger.warn("Guest cart merge failed for user #{current_user.id}: #{result.errors.to_sentence}")
    flash.now[:alert] = "We could not move the items from your guest cart. Please add them again."
  end
end
