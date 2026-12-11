require "rails_helper"

RSpec.describe "Cart page", type: :request do
  let(:category) { create(:category) }
  let(:soup) { create(:item, :with_image, category:, name: "Tomato Soup", price: "5.00") }
  let(:burger) { create(:item, :with_image, category:, name: "Beef Burger", price: "12.50") }

  def add_to_cart(item, quantity = 1)
    post cart_items_path, params: { cart_item: { item_id: item.id, quantity: } }
  end

  it "shows the empty state and never creates a cart on page views" do
    expect do
      get root_path
      get item_path(soup)
      get cart_path
    end.not_to change(Cart, :count)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("<title>Cart | Dinner Dash</title>", "Your cart is empty.", "Browse the menu")
    expect(response.body).to include('aria-label="Cart, 0 items"')
    expect(session[:cart_token]).to be_nil
  end

  it "lists the lines with prices, the subtotal and the guest checkout links" do
    add_to_cart(soup, 2)
    add_to_cart(burger)

    get cart_path

    expect(response.body).to include("Tomato Soup", "Beef Burger", "$10.00", "$12.50", "$22.50")
    expect(response.body).to include("Delivery fee is shown at checkout.", "Log in to check out", "Create an account")
    expect(response.body).to include('aria-label="Cart, 3 items"')
    assert_select "#cart_summary a[href='#{new_user_session_path}']", text: "Log in to check out"
  end

  it "sends a guest back to the cart after logging in from it" do
    user = create(:user)
    get cart_path

    post user_session_path, params: { user: { email: user.email, password: user.password } }

    expect(response).to redirect_to(cart_path)
  end

  it "links a logged in customer to checkout" do
    sign_in create(:user)
    add_to_cart(soup)

    get cart_path

    assert_select "#cart_summary a[href='#{new_checkout_path}']", text: "Checkout"
    expect(response.body).not_to include("Log in to check out")
  end

  it "disables checkout for a logged in customer while a line cannot be ordered" do
    sign_in create(:user)
    add_to_cart(soup)
    soup.update!(status: :unavailable)

    get cart_path

    assert_select "#cart_summary button[disabled]", text: "Checkout"
    assert_select "#cart_summary a[href='#{new_checkout_path}']", count: 0
  end

  it "blocks checkout for a customer whose email is not confirmed and offers a new link" do
    sign_in create(:user, :unconfirmed)
    add_to_cart(soup)

    get cart_path

    assert_select "#cart_summary #checkout-confirm-note", text: "Confirm your email to place an order."
    assert_select "#cart_summary button[disabled][aria-describedby='checkout-confirm-note']", text: "Checkout"
    assert_select "#cart_summary a[href='#{new_checkout_path}']", count: 0
    assert_select "#cart_summary form[action='#{user_confirmation_path}']" do
      assert_select "input[name='return_to'][value='#{cart_path}']"
      assert_select "button", text: "Resend confirmation email"
    end
  end

  it "names both reasons when an unconfirmed customer also has a blocked line" do
    sign_in create(:user, :unconfirmed)
    add_to_cart(soup)
    soup.update!(status: :unavailable)

    get cart_path

    assert_select "#cart_summary button[disabled][aria-describedby='checkout-blocked-note checkout-confirm-note']"
  end

  it "shows no confirmation note or resend button to a confirmed customer" do
    sign_in create(:user)
    add_to_cart(soup)

    get cart_path

    expect(response.body).not_to include("Confirm your email to place an order.", "Resend confirmation email")
  end

  it "marks problem lines, leaves them out of the subtotal and blocks checkout" do
    add_to_cart(soup)
    add_to_cart(burger)
    soup.update!(status: :unavailable)

    get cart_path

    expect(response.body).to include("Sold out", "Not included", "Some items can't be ordered right now.")
    assert_select "#cart_summary dd", text: "$12.50"
    assert_select "#cart_summary button[disabled]", text: "Log in to check out"
  end

  it "does not link to a retired item that is still in the cart" do
    add_to_cart(soup)
    soup.update!(status: :retired)

    get cart_path

    expect(response.body).to include("No longer available")
    assert_select "#cart_contents a", text: "Tomato Soup", count: 0
  end

  it "never shows another visitor's cart" do
    create(:cart).add_item(soup, 2)

    get cart_path

    expect(response.body).to include("Your cart is empty.")
    expect(response.body).not_to include("Tomato Soup")
  end
end
