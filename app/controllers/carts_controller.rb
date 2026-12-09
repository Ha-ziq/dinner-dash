class CartsController < ApplicationController
  def show
    # A guest who logs in or signs up from here comes back to the cart, already merged.
    store_location_for(:user, cart_path) unless user_signed_in?
    current_cart.lines_with_images
  end
end
