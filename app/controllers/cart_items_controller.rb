# Cart lines are always loaded through current_cart, so nobody can reach another person's lines.
class CartItemsController < ApplicationController
  before_action :set_line, only: [ :update, :destroy ]

  def create
    item = Item.find(create_params[:item_id])
    @cart_item = current_cart.add_item(item, create_params.fetch(:quantity, 1))
    return respond_with_alert if @cart_item.errors.any?

    remember_guest_cart
    respond_to do |format|
      format.turbo_stream
      format.html { redirect_back_or_to root_path, notice: "Added to cart.", status: :see_other, allow_other_host: false }
    end
  end

  def update
    @cart_item = current_cart.update_quantity(@line.item, update_params[:quantity])
    return respond_with_alert if @cart_item.errors.any?

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to cart_path, notice: "Quantity updated.", status: :see_other }
    end
  end

  def destroy
    @cart_item = current_cart.remove_item(@line.item)
    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to cart_path, notice: "Removed from cart.", status: :see_other }
    end
  end

  private

  def set_line
    @line = current_cart.cart_items.find(params[:id])
  end

  def create_params
    params.expect(cart_item: [ :item_id, :quantity ])
  end

  def update_params
    params.expect(cart_item: [ :quantity ])
  end

  # On a failed update, alert.turbo_stream.erb also redraws the line from @line,
  # which still holds the saved quantity.
  def respond_with_alert
    @message = @cart_item.errors.full_messages.to_sentence
    respond_to do |format|
      format.turbo_stream { render :alert, status: :unprocessable_content }
      format.html { redirect_back_or_to root_path, alert: @message, status: :see_other, allow_other_host: false }
    end
  end
end
