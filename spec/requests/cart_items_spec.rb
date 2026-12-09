require "rails_helper"

RSpec.describe "Cart items", type: :request do
  let(:turbo_stream) { { "Accept" => "text/vnd.turbo-stream.html, text/html, application/xhtml+xml" } }
  let(:category) { create(:category) }
  let(:soup) { create(:item, category:, name: "Tomato Soup", price: "5.00") }
  let(:burger) { create(:item, category:, name: "Beef Burger", price: "12.50") }

  def add_to_cart(item, quantity: nil, headers: turbo_stream)
    post cart_items_path, params: { cart_item: { item_id: item.id, quantity: }.compact }, headers:
  end

  def guest_cart
    Cart.find_by!(token: session[:cart_token])
  end

  describe "POST /cart_items" do
    it "saves a guest cart on the first add and answers with a Turbo Stream" do
      expect { add_to_cart(soup) }.to change(Cart, :count).by(1)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(response.body).to include('target="cart_link"', 'target="cart_mobile_bar"', 'target="flash_messages"')
      expect(response.body).to include("Added to cart.", 'aria-label="Cart, 1 item"', "View cart (1) - $5.00")
      expect(guest_cart.cart_items.sole.quantity).to eq(1)
    end

    it "adds the chosen quantity and sums repeated adds of the same item" do
      add_to_cart(soup, quantity: 2)
      add_to_cart(soup, quantity: 3)

      expect(Cart.count).to eq(1)
      expect(guest_cart.cart_items.sole.quantity).to eq(5)
      expect(response.body).to include('aria-label="Cart, 5 items"')
    end

    it "caps repeated adds at the maximum per line" do
      add_to_cart(soup, quantity: CartItem::MAX_QUANTITY)
      add_to_cart(soup, quantity: 1)

      expect(guest_cart.cart_items.sole.quantity).to eq(CartItem::MAX_QUANTITY)
    end

    it "uses the logged in customer's own cart and no guest token" do
      user = create(:user)
      sign_in user

      add_to_cart(soup, quantity: 2)

      expect(Cart.find_by!(user:).cart_items.sole.quantity).to eq(2)
      expect(session[:cart_token]).to be_nil
    end

    it "refuses a sold out item with a clear reason and saves nothing" do
      sold_out = create(:item, :unavailable, category:)

      expect { add_to_cart(sold_out) }.not_to change(Cart, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('target="flash_messages"', "This item is sold out.")
      expect(session[:cart_token]).to be_nil
    end

    it "refuses a retired item" do
      add_to_cart(create(:item, :retired, category:))

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("This item is no longer on the menu.")
    end

    it "refuses quantities outside 1 to the maximum" do
      add_to_cart(soup, quantity: 0)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Quantity must be greater than 0")

      add_to_cart(soup, quantity: CartItem::MAX_QUANTITY + 1)
      expect(response).to have_http_status(:unprocessable_content)
      expect(CartItem.count).to eq(0)
    end

    it "returns 404 for an unknown item" do
      post cart_items_path, params: { cart_item: { item_id: 0 } }, headers: turbo_stream

      expect(response).to have_http_status(:not_found)
    end

    it "redirects with a message when the browser asks for HTML" do
      add_to_cart(soup, headers: { "HTTP_REFERER" => item_url(soup) })

      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to(item_url(soup))
      expect(flash[:notice]).to eq("Added to cart.")

      add_to_cart(create(:item, :unavailable, category:), headers: {})
      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("This item is sold out.")
    end
  end

  describe "PATCH /cart_items/:id" do
    let(:line) do
      add_to_cart(soup, quantity: 2)
      guest_cart.cart_items.sole
    end

    it "changes the quantity and redraws the line total, summary and badge" do
      patch cart_item_path(line), params: { cart_item: { quantity: 4 } }, headers: turbo_stream

      expect(response).to have_http_status(:ok)
      expect(line.reload.quantity).to eq(4)
      expect(response.body).to include(%(target="total_cart_item_#{line.id}"), "$20.00")
      expect(response.body).to include('target="cart_summary"', 'aria-label="Cart, 4 items"')
    end

    it "refuses zero and quantities above the maximum and redraws the saved line" do
      patch cart_item_path(line), params: { cart_item: { quantity: 0 } }, headers: turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Quantity must be greater than 0", %(target="cart_item_#{line.id}"))

      patch cart_item_path(line), params: { cart_item: { quantity: CartItem::MAX_QUANTITY + 1 } }, headers: turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(line.reload.quantity).to eq(2)
    end
  end

  describe "DELETE /cart_items/:id" do
    it "removes one line and keeps the rest of the cart" do
      add_to_cart(soup)
      add_to_cart(burger)
      line = guest_cart.cart_items.find_by!(item: soup)

      delete cart_item_path(line), headers: turbo_stream

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('action="remove"', %(target="cart_item_#{line.id}"), "Removed from cart.")
      expect(response.body).to include('target="cart_summary"', 'aria-label="Cart, 1 item"')
      expect(guest_cart.cart_items.map(&:item)).to eq([ burger ])
    end

    it "shows the empty state when the last line is removed" do
      add_to_cart(soup)

      delete cart_item_path(guest_cart.cart_items.sole), headers: turbo_stream

      expect(response.body).to include('target="cart_contents"', "Your cart is empty.")
    end

    it "redirects to the cart when the browser asks for HTML" do
      add_to_cart(soup)

      delete cart_item_path(guest_cart.cart_items.sole)

      expect(response).to redirect_to(cart_path)
      expect(response).to have_http_status(:see_other)
    end
  end

  describe "access to other people's carts" do
    let(:other_line) { create(:cart, :for_user).add_item(soup, 2) }

    it "returns 404 to a guest who changes or removes someone else's line" do
      patch cart_item_path(other_line), params: { cart_item: { quantity: 5 } }, headers: turbo_stream
      expect(response).to have_http_status(:not_found)

      delete cart_item_path(other_line), headers: turbo_stream
      expect(response).to have_http_status(:not_found)
      expect(other_line.reload.quantity).to eq(2)
    end

    it "returns 404 to a customer who changes another customer's line, even with a cart of their own" do
      sign_in create(:user)
      add_to_cart(burger)

      patch cart_item_path(other_line), params: { cart_item: { quantity: 5 } }, headers: turbo_stream
      expect(response).to have_http_status(:not_found)

      delete cart_item_path(other_line), headers: turbo_stream
      expect(response).to have_http_status(:not_found)
      expect(other_line.reload.quantity).to eq(2)
    end

    it "returns 404 to a guest who touches another guest's line" do
      guest_line = create(:cart).add_item(soup, 1)
      add_to_cart(burger)

      delete cart_item_path(guest_line), headers: turbo_stream

      expect(response).to have_http_status(:not_found)
      expect(CartItem.exists?(guest_line.id)).to be(true)
    end
  end

  describe "merging the guest cart" do
    let(:user) { create(:user) }

    it "merges into the existing cart when the guest logs in" do
      user_cart = create(:cart, :for_user, user:)
      user_cart.add_item(soup, 1)
      add_to_cart(soup, quantity: 2)
      add_to_cart(burger)
      guest_cart_id = guest_cart.id

      post user_session_path, params: { user: { email: user.email, password: user.password } }
      follow_redirect!

      lines = Cart.find(user_cart.id).lines.to_h { |line| [ line.item, line.quantity ] }
      expect(lines).to eq(soup => 3, burger => 1)
      expect(Cart.exists?(guest_cart_id)).to be(false)
      expect(session[:cart_token]).to be_nil
    end

    it "moves the guest cart to the new account on sign up" do
      add_to_cart(soup, quantity: 2)

      post user_registration_path, params: {
        user: { name: "Sam Guest", email: "sam@example.test", password: "password123", password_confirmation: "password123" }
      }
      follow_redirect!

      new_cart = Cart.find_by!(user: User.find_by!(email: "sam@example.test"))
      expect(new_cart.cart_items.sole.quantity).to eq(2)
      expect(Cart.where(user_id: nil)).to be_empty
    end

    it "tells the customer when the merge fails and stops retrying it" do
      add_to_cart(soup)
      failed = Carts::MergeGuestCart::Result.new(cart: nil, errors: [ "Your cart is full." ])
      allow(Carts::MergeGuestCart).to receive(:call).and_return(failed)
      sign_in user

      get root_path

      expect(response.body).to include("We could not move the items from your guest cart. Please add them again.")
      expect(session[:cart_token]).to be_nil
    end
  end
end
