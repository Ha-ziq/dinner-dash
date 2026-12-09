require "rails_helper"

RSpec.describe Carts::MergeGuestCart do
  let(:user) { create(:user) }
  let(:category) { create(:category) }
  let(:soup) { create(:item, category:, name: "Tomato Soup") }
  let(:burger) { create(:item, category:, name: "Beef Burger") }
  let(:guest_cart) { create(:cart) }

  def quantities(cart)
    Cart.find(cart.id).lines.to_h { |line| [ line.item.name, line.quantity ] }
  end

  it "moves the guest lines into a new cart for the user and deletes the guest cart" do
    guest_cart.add_item(soup, 2)

    result = described_class.call(user:, token: guest_cart.token)

    expect(result).to be_success
    expect(result.cart.user).to eq(user)
    expect(quantities(result.cart)).to eq("Tomato Soup" => 2)
    expect(Cart.exists?(guest_cart.id)).to be(false)
  end

  it "adds up quantities per item with the user's existing cart" do
    user_cart = create(:cart, :for_user, user:)
    user_cart.add_item(soup, 1)
    guest_cart.add_item(soup, 2)
    guest_cart.add_item(burger, 1)

    result = described_class.call(user:, token: guest_cart.token)

    expect(result.cart).to eq(user_cart)
    expect(quantities(user_cart)).to eq("Tomato Soup" => 3, "Beef Burger" => 1)
  end

  it "caps the summed quantity at the maximum per line" do
    create(:cart, :for_user, user:).add_item(soup, CartItem::MAX_QUANTITY - 1)
    guest_cart.add_item(soup, 5)

    result = described_class.call(user:, token: guest_cart.token)

    expect(quantities(result.cart)).to eq("Tomato Soup" => CartItem::MAX_QUANTITY)
  end

  it "drops lines whose items can no longer be ordered" do
    guest_cart.add_item(soup, 1)
    guest_cart.add_item(burger, 1)
    burger.update!(status: :unavailable)

    result = described_class.call(user:, token: guest_cart.token)

    expect(result).to be_success
    expect(quantities(result.cart)).to eq("Tomato Soup" => 1)
    expect(Cart.exists?(guest_cart.id)).to be(false)
  end

  it "does nothing when the guest cart no longer exists" do
    user_cart = create(:cart, :for_user, user:)

    result = described_class.call(user:, token: "missing-token")

    expect(result).to be_success
    expect(result.cart).to eq(user_cart)
    expect(Cart.count).to eq(1)
  end

  it "never merges another user's cart through its token" do
    other_cart = create(:cart, :for_user)
    other_cart.update_column(:token, "other-token")

    described_class.call(user:, token: "other-token")

    expect(Cart.exists?(other_cart.id)).to be(true)
    expect(Cart.find_by(user:)).to be_nil
  end

  it "rolls everything back when a line cannot be added" do
    user_cart = create(:cart, :for_user, user:)
    user_cart.add_item(soup, 1)
    guest_cart.add_item(soup, 2)
    guest_cart.add_item(burger, 1)
    # The soup quantity is summed first, then the burger does not fit in a one-line cart.
    stub_const("Cart::MAX_LINES", 1)

    result = described_class.call(user:, token: guest_cart.token)

    expect(result).not_to be_success
    expect(result.errors).to eq([ "Your cart is full. Remove an item before adding a new one." ])
    expect(quantities(user_cart)).to eq("Tomato Soup" => 1)
    expect(Cart.exists?(guest_cart.id)).to be(true)
  end
end
