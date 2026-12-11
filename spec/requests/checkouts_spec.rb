require "rails_helper"

RSpec.describe "Checkout", type: :request do
  let(:user) { create(:user, name: "Sam Customer") }
  let(:category) { create(:category) }
  let(:soup) { create(:item, category:, name: "Tomato Soup", price: "5.00") }
  let(:burger) { create(:item, category:, name: "Beef Burger", price: "12.50") }
  let(:order_params) do
    { fulfillment_type: "delivery", customer_name: "Sam Customer", phone: "555 010 2030",
      address_line1: "12 Market Street", city: "Springfield" }
  end

  def fill_cart
    cart = Cart.find_or_create_by!(user:)
    cart.add_item(soup, 2)
    cart.add_item(burger, 1)
    cart
  end

  def place_order(params = order_params)
    post checkout_path, params: { order: params }
  end

  describe "GET /checkout/new" do
    it "sends a guest to log in and back to checkout afterwards" do
      get new_checkout_path

      expect(response).to redirect_to(new_user_session_path)

      fill_cart
      post user_session_path, params: { user: { email: user.email, password: user.password } }
      expect(response).to redirect_to(new_checkout_path)
    end

    it "redirects to the cart when the cart is empty" do
      sign_in user

      get new_checkout_path

      expect(response).to redirect_to(cart_path)
      expect(flash[:alert]).to eq("Your cart is empty. Add something from the menu first.")
    end

    it "redirects to the cart when a line cannot be ordered" do
      sign_in user
      fill_cart
      soup.update!(status: :unavailable)

      get new_checkout_path

      expect(response).to redirect_to(cart_path)
      expect(flash[:alert]).to start_with("Some items in your cart can't be ordered right now.")
    end

    it "shows the form with the name prefilled, delivery chosen and the summary" do
      sign_in user
      fill_cart

      get new_checkout_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("<title>Checkout | Dinner Dash</title>")
      assert_select "input[name='order[customer_name]'][value='Sam Customer']"
      assert_select "input[type=radio][value=delivery][checked]"
      assert_select "fieldset[data-fulfillment-toggle-target=address]:not([hidden])"
      assert_select "#checkout_summary", text: /Tomato Soup.*\$10\.00.*Beef Burger.*\$12\.50.*\$22\.50.*\$3\.00.*\$25\.50/m
      assert_select "input[type=submit][value='Place order'][data-turbo-submits-with]"
      assert_select "#cart_mobile_bar", count: 0
    end
  end

  describe "POST /checkout" do
    it "sends a guest to log in" do
      place_order

      expect(response).to redirect_to(new_user_session_path)
    end

    it "places the order and redirects to the order page" do
      sign_in user
      fill_cart

      expect { place_order }.to change(Order, :count).by(1)

      order = Order.last
      expect(response).to redirect_to(order_path(order))
      expect(response).to have_http_status(:see_other)
      expect(flash[:notice]).to eq("Your order is placed. Order #{order.order_number}.")
      expect(order.total_cents).to eq(2_550)
      expect(user.cart.cart_items).to be_empty
    end

    it "places a pickup order without an address or fee" do
      sign_in user
      fill_cart

      place_order(fulfillment_type: "pickup", customer_name: "Sam Customer", phone: "555 010 2030")

      expect(Order.last).to have_attributes(fulfillment_type: "pickup", delivery_fee_cents: 0, total_cents: 2_250)
    end

    it "ignores totals and status sent in the params" do
      sign_in user
      fill_cart

      place_order(order_params.merge(total_cents: 1, subtotal_cents: 1, delivery_fee_cents: 0, status: "completed"))

      expect(Order.last).to have_attributes(subtotal_cents: 2_250, delivery_fee_cents: 300, total_cents: 2_550,
        status: "ordered")
    end

    it "shows the form again with field errors and keeps the values" do
      sign_in user
      fill_cart

      expect { place_order(order_params.merge(phone: "abc", city: "")) }.not_to change(Order, :count)

      expect(response).to have_http_status(:unprocessable_content)
      assert_select "#order_phone_errors", text: /Phone must be 7 to 20 digits/
      assert_select "#order_city_errors", text: "City can't be blank"
      assert_select "input[name='order[address_line1]'][value='12 Market Street']"
      expect(user.cart.cart_items.count).to eq(2)
    end

    it "keeps the address hidden when a pickup order is shown again with errors" do
      sign_in user
      fill_cart

      place_order(fulfillment_type: "pickup", customer_name: "", phone: "555 010 2030")

      expect(response).to have_http_status(:unprocessable_content)
      assert_select "fieldset[data-fulfillment-toggle-target=address][hidden][disabled]"
      assert_select "#checkout_summary dd", text: "Free"
    end

    it "redirects to the cart when the cart became empty, for example after a double submit" do
      sign_in user
      fill_cart
      place_order

      expect { place_order }.not_to change(Order, :count)
      expect(response).to redirect_to(cart_path)
    end

    it "redirects to the cart when an item became unavailable" do
      sign_in user
      fill_cart
      burger.update!(status: :retired)

      expect { place_order }.not_to change(Order, :count)
      expect(response).to redirect_to(cart_path)
    end
  end

  describe "a customer whose email is not confirmed" do
    let(:user) { create(:user, :unconfirmed, name: "Sam Customer") }
    let(:alert) { "Please confirm your email before placing an order. We sent you a link." }

    it "is sent back to the cart from the checkout page" do
      sign_in user
      fill_cart

      get new_checkout_path

      expect(response).to redirect_to(cart_path)
      expect(response).to have_http_status(:see_other)
      expect(flash[:alert]).to eq(alert)
    end

    it "cannot place an order and keeps the cart as it was" do
      sign_in user
      cart = fill_cart

      expect { place_order }.not_to change(Order, :count)
      expect(response).to redirect_to(cart_path)
      expect(flash[:alert]).to eq(alert)
      expect(cart.cart_items.count).to eq(2)
    end

    it "can check out once the email is confirmed" do
      sign_in user
      fill_cart
      user.confirm

      expect { place_order }.to change(Order, :count).by(1)
    end
  end
end
