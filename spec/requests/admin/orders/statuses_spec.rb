require "rails_helper"

RSpec.describe "Admin order statuses", type: :request do
  let(:admin) { create(:user, :admin) }
  let(:customer) { create(:user, name: "Robin Buyer", email: "robin@example.test") }
  let(:order) { create(:order, :with_items, user: customer, customer_name: "Robin Buyer") }

  def turbo_stream_headers
    { "Accept" => "text/vnd.turbo-stream.html, text/html" }
  end

  describe "access control" do
    it "sends guests to log in and changes nothing" do
      patch admin_order_status_path(order), params: { status: "preparing" }

      expect(response).to redirect_to(new_user_session_path)
      expect(order.reload).to be_ordered
    end

    it "denies customers, even for their own order" do
      sign_in customer

      patch admin_order_status_path(order), params: { status: "cancelled" }

      expect(response).to have_http_status(:see_other)
      expect(flash[:alert]).to eq("You are not allowed to do that.")
      expect(order.reload).to be_ordered
    end

    it "returns 404 for an order that does not exist" do
      sign_in admin

      patch admin_order_status_path(order_id: 0), params: { status: "preparing" }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /admin/orders/:order_id/status" do
    before { sign_in admin }

    {
      ordered: %w[preparing cancelled],
      preparing: %w[completed cancelled]
    }.each do |from, targets|
      targets.each do |target|
        it "moves a #{from} order to #{target}" do
          subject_order = create(:order, :with_items, status: from)

          patch admin_order_status_path(subject_order), params: { status: target }, headers: turbo_stream_headers

          expect(response).to have_http_status(:ok)
          expect(subject_order.reload.status).to eq(target)
          expect(subject_order.public_send(Order::STATUS_TIMESTAMPS.fetch(target))).to be_present
          expect(response.body).to include("Order #{subject_order.order_number} is now #{target}.")
        end
      end
    end

    {
      ordered: %w[ordered completed],
      preparing: %w[ordered preparing],
      completed: %w[ordered preparing completed cancelled],
      cancelled: %w[ordered preparing completed cancelled]
    }.each do |from, targets|
      targets.each do |target|
        it "refuses to move a #{from} order to #{target}" do
          subject_order = create(:order, :with_items, status: from)

          patch admin_order_status_path(subject_order), params: { status: target }, headers: turbo_stream_headers

          expect(response).to have_http_status(:unprocessable_content)
          expect(subject_order.reload.status).to eq(from.to_s)
          expect(response.body).to include("cannot be changed to")
        end
      end
    end

    it "rejects an unknown or missing status without a server error" do
      [ "shipped", "", nil, [ "preparing" ] ].each do |value|
        patch admin_order_status_path(order), params: { status: value }, headers: turbo_stream_headers

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Unknown order status.")
      end
      expect(order.reload).to be_ordered
    end

    it "replies with Turbo Streams for the badge, status card, list row, tab counts and a toast" do
      patch admin_order_status_path(order), params: { status: "preparing" }, headers: turbo_stream_headers

      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      body = response.body
      expect(body).to include(%(action="append" target="flash_messages"))
      %w[status_badge status_card list_status quick_action].each do |prefix|
        expect(body).to include(%(action="replace" target="#{prefix}_order_#{order.id}"))
      end
      expect(body).to include(%(action="update" target="status_count_preparing"><template>1</template>))
      expect(body).to include(%(action="update" target="status_count_ordered"><template>0</template>))
      expect(body).to include("Mark completed")
    end

    it "shows the real status after a failed change" do
      order.update!(status: :preparing, preparing_at: Time.current)

      patch admin_order_status_path(order), params: { status: "preparing" }, headers: turbo_stream_headers

      expect(response.body).to include(%(role="alert"), "Mark completed")
    end

    it "redirects back with a notice when Turbo is not used" do
      patch admin_order_status_path(order), params: { status: "preparing" },
        headers: { "HTTP_REFERER" => admin_orders_url(status: "ordered") }

      expect(response).to redirect_to(admin_orders_url(status: "ordered"))
      expect(flash[:notice]).to eq("Order #{order.order_number} is now preparing.")
    end

    it "redirects to the order page with an alert for a bad change when Turbo is not used" do
      patch admin_order_status_path(order), params: { status: "completed" }

      expect(response).to redirect_to(admin_order_path(order))
      expect(response).to have_http_status(:see_other)
      expect(flash[:alert]).to eq("An order that is ordered cannot be changed to completed.")
    end
  end
end
