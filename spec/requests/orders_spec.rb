require "rails_helper"

RSpec.describe "Orders", type: :request do
  let(:user) { create(:user) }
  let(:order) { create(:order, :with_items, user:, notes: "Ring twice") }

  describe "GET /orders/:id" do
    it "sends a guest to log in" do
      get order_path(order)

      expect(response).to redirect_to(new_user_session_path)
    end

    it "shows the customer's own order" do
      sign_in user

      get order_path(order)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("<title>Order #{order.order_number} | Dinner Dash</title>")
      expect(response.body).to include(order.order_number, "Ordered", "12 Market Street", "Ring twice", "Delivery")
      order.order_items.each { |line| expect(response.body).to include(line.item_name) }
      expect(response.body).to include("$25.00", "$3.00", "$28.00")
    end

    it "shows the placed time in the restaurant's time zone" do
      sign_in user
      late_order = create(:order, :with_items, user:, placed_at: Time.utc(2026, 12, 9, 19, 30))

      get order_path(late_order)

      expect(response.body).to include("Placed December 10, 2026 00:30")
    end

    it "shows pickup orders without an address" do
      sign_in user
      pickup = create(:order, :with_items, :pickup, user:)

      get order_path(pickup)

      expect(response.body).to include("Pickup", "Collect from", "Free")
      expect(response.body).not_to include("12 Market Street")
    end

    it "gives a 404 for another customer's order" do
      sign_in create(:user)

      get order_path(order)

      expect(response).to have_http_status(:not_found)
    end

    it "shows the timeline and the cancel button while the order is ordered" do
      sign_in user

      get order_path(order)

      expect(response.body).to include('aria-current="step"', "Status", "Not yet", "Cancel order",
        "Cancel this order? This cannot be undone.", 'data-confirm-button="Cancel order"',
        'data-controller="confirm-dialog"', "Please confirm")
    end

    it "explains why a preparing order cannot be cancelled" do
      sign_in user
      preparing = create(:order, :with_items, :preparing, user:)

      get order_path(preparing)

      expect(response.body).to include("This order is already being prepared. Please contact the restaurant to cancel.")
      expect(response.body).not_to include("Cancel order")
    end
  end

  describe "GET /orders" do
    it "sends a guest to log in" do
      get orders_path

      expect(response).to redirect_to(new_user_session_path)
    end

    it "lists only the customer's own orders, newest first, with count, total and status" do
      sign_in user
      older = create(:order, :with_items, user:, placed_at: 2.days.ago, items_count: 3)
      newer = create(:order, :with_items, :cancelled, user:, placed_at: 1.hour.ago)
      someone_else = create(:order, :with_items)

      get orders_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("<title>My orders | Dinner Dash</title>", "3 items", "Cancelled",
        ActiveSupport::NumberHelper.number_to_currency(older.total_cents.to_d / 100))
      expect(response.body.index(newer.order_number)).to be < response.body.index(older.order_number)
      expect(response.body).not_to include(someone_else.order_number)
    end

    it "shows 10 orders per page" do
      sign_in user
      create_list(:order, 11, :with_items, user:, items_count: 1)

      get orders_path
      expect(response.body.scan(/DD-\d{6}-[A-Z0-9]{5}/).uniq.size).to eq(10)

      get orders_path(page: 2)
      expect(response.body.scan(/DD-\d{6}-[A-Z0-9]{5}/).uniq.size).to eq(1)
    end

    it "sends a page past the end to the last page instead of saying there are no orders" do
      sign_in user
      create(:order, :with_items, user:)

      get orders_path(page: 50)
      expect(response).to redirect_to("/orders?page=1")

      follow_redirect!
      expect(response.body).not_to include("You have no orders yet.")
    end

    it "shows the empty state when there are no orders" do
      sign_in user

      get orders_path

      expect(response.body).to include("You have no orders yet.", "Browse the menu")
    end

    it "links to the page from the account menu" do
      sign_in user

      get root_path

      expect(response.body).to include(%(href="#{orders_path}"), "My orders")
    end
  end

  describe "PATCH /orders/:id/cancel" do
    it "sends a guest to log in and changes nothing" do
      patch cancel_order_path(order)

      expect(response).to redirect_to(new_user_session_path)
      expect(order.reload).to be_ordered
    end

    it "cancels the customer's ordered order" do
      sign_in user

      patch cancel_order_path(order)

      expect(response).to redirect_to(order_path(order))
      expect(response).to have_http_status(:see_other)
      expect(flash[:notice]).to eq("Your order is cancelled.")
      expect(order.reload).to be_cancelled
      expect(order.cancelled_at).to be_present
    end

    it "refuses to cancel an order that is being prepared" do
      sign_in user
      preparing = create(:order, :with_items, :preparing, user:)

      patch cancel_order_path(preparing), headers: { "HTTP_REFERER" => order_url(preparing) }

      expect(response).to redirect_to(order_url(preparing))
      expect(flash[:alert]).to eq("You are not allowed to do that.")
      expect(preparing.reload).to be_preparing
    end

    it "gives a 404 for another customer's order and changes nothing" do
      sign_in create(:user)

      patch cancel_order_path(order)

      expect(response).to have_http_status(:not_found)
      expect(order.reload).to be_ordered
    end
  end
end
