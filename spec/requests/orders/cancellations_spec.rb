require "rails_helper"

RSpec.describe "Order cancellations", type: :request do
  let(:user) { create(:user) }
  let(:order) { create(:order, :with_items, user:, notes: "Ring twice") }

  describe "POST /orders/:order_id/cancellation" do
    it "sends a guest to log in and changes nothing" do
      post order_cancellation_path(order)

      expect(response).to redirect_to(new_user_session_path)
      expect(order.reload).to be_ordered
    end

    it "cancels the customer's ordered order" do
      sign_in user

      post order_cancellation_path(order)

      expect(response).to redirect_to(order_path(order))
      expect(response).to have_http_status(:see_other)
      expect(flash[:notice]).to eq("Your order is cancelled.")
      expect(order.reload).to be_cancelled
      expect(order.cancelled_at).to be_present
    end

    it "refuses to cancel an order that is being prepared" do
      sign_in user
      preparing = create(:order, :with_items, :preparing, user:)

      post order_cancellation_path(preparing), headers: { "HTTP_REFERER" => order_url(preparing) }

      expect(response).to redirect_to(order_url(preparing))
      expect(flash[:alert]).to eq("You are not allowed to do that.")
      expect(preparing.reload).to be_preparing
    end

    it "gives a 404 for another customer's order and changes nothing" do
      sign_in create(:user)

      post order_cancellation_path(order)

      expect(response).to have_http_status(:not_found)
      expect(order.reload).to be_ordered
    end
  end
end
