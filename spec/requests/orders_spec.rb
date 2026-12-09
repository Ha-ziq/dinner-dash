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
  end
end
