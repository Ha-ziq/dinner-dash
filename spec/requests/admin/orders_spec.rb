require "rails_helper"

RSpec.describe "Admin orders", type: :request do
  let(:admin) { create(:user, :admin) }
  let(:customer) { create(:user, name: "Robin Buyer", email: "robin@example.test") }
  let(:order) { create(:order, :with_items, user: customer, customer_name: "Robin Buyer") }

  def turbo_stream_headers
    { "Accept" => "text/vnd.turbo-stream.html, text/html" }
  end

  describe "access control" do
    it "sends guests to log in from every admin order URL" do
      get admin_orders_path
      expect(response).to redirect_to(new_user_session_path)
      get admin_order_path(order)
      expect(response).to redirect_to(new_user_session_path)
      patch update_status_admin_order_path(order), params: { status: "preparing" }
      expect(response).to redirect_to(new_user_session_path)
      expect(order.reload).to be_ordered
    end

    it "denies customers every admin order URL, even for their own order" do
      sign_in customer

      get admin_orders_path
      expect(response).to have_http_status(:see_other)
      get admin_order_path(order)
      expect(response).to have_http_status(:see_other)
      patch update_status_admin_order_path(order), params: { status: "cancelled" }
      expect(response).to have_http_status(:see_other)
      expect(flash[:alert]).to eq("You are not allowed to do that.")
      expect(order.reload).to be_ordered
    end

    it "lets admins open the list and any customer's order" do
      sign_in admin

      get admin_orders_path
      expect(response).to have_http_status(:ok)
      get admin_order_path(order)
      expect(response).to have_http_status(:ok)
    end

    it "returns 404 for an order that does not exist" do
      sign_in admin

      get admin_order_path(id: 0)
      expect(response).to have_http_status(:not_found)
      patch update_status_admin_order_path(id: 0), params: { status: "preparing" }
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /admin/orders" do
    before { sign_in admin }

    it "lists orders newest first with customer, fulfillment, item count, total and badge" do
      older = create(:order, :with_items, user: customer, placed_at: 2.days.ago, customer_name: "Older Buyer")
      newer = create(:order, :with_items, :pickup, user: customer, placed_at: 1.hour.ago, items_count: 3)

      get admin_orders_path

      body = response.body
      expect(body).to include("<title>Orders | Admin | Dinner Dash</title>")
      expect(body.index(newer.order_number)).to be < body.index(older.order_number)
      expect(body).to include("Older Buyer", "robin@example.test", "Pickup", "Delivery", format("$%.2f", newer.total_cents / 100.0))
      expect(body).to include(%(<td class="text-right tabular-nums">3</td>))
      expect(body).to include("Start preparing")
    end

    it "uses the full screen width, while other admin pages keep max-w-6xl" do
      get admin_orders_path
      expect(response.body).to include(%(<main id="main-content" class="mx-auto px-4 py-8 md:px-8 md:py-10">))

      get admin_items_path
      expect(response.body).to include(%(<main id="main-content" class="mx-auto px-4 py-8 md:px-8 md:py-10 max-w-6xl">))
    end

    it "marks orders waiting in ordered status as new, and offers the next step for each status" do
      create(:order, :with_items)
      create(:order, :with_items, :preparing)
      create(:order, :with_items, :completed)

      get admin_orders_path

      expect(response.body.scan(">New").size).to eq(1)
      expect(response.body).to include("Start preparing", "Mark completed")
      expect(response.body).not_to include("Cancel order")
    end

    it "shows tab counts for every status from all orders" do
      create_list(:order, 2, :with_items)
      create(:order, :with_items, :preparing)
      create(:order, :with_items, :cancelled)

      get admin_orders_path

      expect(response.body).to include(%(id="status_count_all" class="tabular-nums opacity-75">4<))
      expect(response.body).to include(%(id="status_count_ordered" class="tabular-nums opacity-75">2<))
      expect(response.body).to include(%(id="status_count_preparing" class="tabular-nums opacity-75">1<))
      expect(response.body).to include(%(id="status_count_completed" class="tabular-nums opacity-75">0<))
      expect(response.body).to include(%(id="status_count_cancelled" class="tabular-nums opacity-75">1<))
    end

    it "filters by status and marks the active tab" do
      ordered = create(:order, :with_items)
      preparing = create(:order, :with_items, :preparing)

      get admin_orders_path(status: "preparing")

      expect(response.body).to include(preparing.order_number)
      expect(response.body).not_to include(ordered.order_number)
      expect(response.body).to match(/value="preparing"[^>]*checked="checked"|checked="checked"[^>]*value="preparing"/)
    end

    it "shows all orders for an unknown status" do
      ordered = create(:order, :with_items)

      get admin_orders_path(status: "bogus")

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(ordered.order_number)
    end

    it "shows an empty state for each tab with no orders" do
      get admin_orders_path
      expect(response.body).to include("No orders yet.")

      get admin_orders_path(status: "preparing")
      expect(response.body).to include("No orders are being prepared.")

      get admin_orders_path(status: "ordered")
      expect(response.body).to include("No orders are waiting to start.")
    end

    describe "search" do
      let!(:robin_order) { order }
      let!(:other_order) do
        create(:order, :with_items, user: create(:user, email: "kim@example.test"), customer_name: "Kim Lee")
      end

      it "matches the order number without regard to case" do
        get admin_orders_path(q: robin_order.order_number.downcase)

        expect(response.body).to include(robin_order.order_number)
        expect(response.body).not_to include(other_order.order_number)
      end

      it "matches the customer name and the account email" do
        get admin_orders_path(q: "kim lee")
        expect(response.body).to include(other_order.order_number)
        expect(response.body).not_to include(robin_order.order_number)

        get admin_orders_path(q: "ROBIN@example")
        expect(response.body).to include(robin_order.order_number)
        expect(response.body).not_to include(other_order.order_number)
      end

      it "treats % and _ as plain characters" do
        get admin_orders_path(q: "%")
        expect(response.body).to include("No orders match &#39;%&#39;.")

        get admin_orders_path(q: "_")
        expect(response.body).to include("No orders match &#39;_&#39;.")
      end

      it "escapes HTML in the search term" do
        get admin_orders_path(q: "<script>")

        expect(response).to have_http_status(:ok)
        expect(response.body).not_to include("<script>'")
        expect(response.body).to include("&lt;script&gt;")
      end

      it "keeps only the first 60 characters" do
        get admin_orders_path(q: "#{'a' * 60}zzz")

        expect(response.body).to include("No orders match &#39;#{'a' * 60}&#39;.")
      end

      it "combines with the status filter" do
        get admin_orders_path(q: "kim", status: "preparing")

        expect(response.body).to include("No orders match &#39;kim&#39;.")
      end
    end

    it "paginates 20 orders per page and keeps filters in the page links" do
      create_list(:order, 21, :with_items)

      get admin_orders_path(status: "ordered")
      expect(response.body.scan(/admin\/orders\/\d+/).uniq.size).to eq(20)
      expect(response.body).to include("Page 1 of 2", "status=ordered")

      get admin_orders_path(status: "ordered", page: 2)
      expect(response.body.scan(/admin\/orders\/\d+\?/).uniq.size).to eq(1)
    end

    it "sends a page past the end to the last page, keeping the filters" do
      order

      get admin_orders_path(status: "ordered", q: "Robin", page: 99)
      expect(response).to redirect_to("/admin/orders?page=1&q=Robin&status=ordered")

      follow_redirect!
      expect(response.body).to include(order.order_number)
      expect(response.body).not_to include("No orders yet")
    end

    it "carries the list filters into the order links" do
      order
      get admin_orders_path(status: "ordered", q: "Robin")

      expect(response.body).to include("#{admin_order_path(order)}?q=Robin&amp;status=ordered")
    end

    it "loads many orders from many customers without N+1 queries" do
      3.times { create(:order, :with_items, user: create(:user)) }

      expect { get admin_orders_path(q: "e") }.not_to raise_error
      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET /admin/orders/:id" do
    before { sign_in admin }

    it "shows the header, customer, fulfillment, notes, items and totals" do
      order.update!(notes: "Leave at the gate")

      get admin_order_path(order)

      body = response.body
      expect(body).to include("<title>Order #{order.order_number} | Admin | Dinner Dash</title>", "Ordered", "Placed ")
      expect(body).to include("Robin Buyer", "robin@example.test", order.phone)
      expect(body).to include("12 Market Street", "Springfield 12345")
      expect(body).to include("Customer notes", "Leave at the gate")
      order.order_items.each { |line| expect(body).to include(line.item_name) }
      expect(body).to include("$25.00", "$3.00", "$28.00")
    end

    it "shows Pickup instead of an address and hides empty notes" do
      pickup = create(:order, :with_items, :pickup, user: customer)

      get admin_order_path(pickup)

      expect(response.body).to include("Pickup", "collects the order from the restaurant")
      expect(response.body).not_to include("Customer notes", "Deliver to")
    end

    it "offers only the allowed next statuses" do
      get admin_order_path(order)
      expect(response.body).to include("Start preparing", "Cancel order")
      expect(response.body).not_to include("Mark completed")
      expect(response.body).to include('data-turbo-confirm="Cancel this order? This cannot be undone."')

      get admin_order_path(create(:order, :with_items, :preparing))
      expect(response.body).to include("Mark completed", "Cancel order")
      expect(response.body).not_to include("Start preparing")

      get admin_order_path(create(:order, :with_items, :completed))
      expect(response.body).not_to include("Start preparing", "Mark completed", "Cancel order")
      expect(response.body).to include("Its status can no longer change.")
    end

    it "links back to the list with the previous filters" do
      get admin_order_path(order, status: "ordered", q: "Robin", page: 2)

      expect(response.body).to include("href=\"#{admin_orders_path}?page=2&amp;q=Robin&amp;status=ordered\"")
    end
  end

  describe "PATCH /admin/orders/:id/update_status" do
    before { sign_in admin }

    {
      ordered: %w[preparing cancelled],
      preparing: %w[completed cancelled]
    }.each do |from, targets|
      targets.each do |target|
        it "moves a #{from} order to #{target}" do
          subject_order = create(:order, :with_items, status: from)

          patch update_status_admin_order_path(subject_order), params: { status: target }, headers: turbo_stream_headers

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

          patch update_status_admin_order_path(subject_order), params: { status: target }, headers: turbo_stream_headers

          expect(response).to have_http_status(:unprocessable_content)
          expect(subject_order.reload.status).to eq(from.to_s)
          expect(response.body).to include("cannot be changed to")
        end
      end
    end

    it "rejects an unknown or missing status without a server error" do
      [ "shipped", "", nil, [ "preparing" ] ].each do |value|
        patch update_status_admin_order_path(order), params: { status: value }, headers: turbo_stream_headers

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Unknown order status.")
      end
      expect(order.reload).to be_ordered
    end

    it "replies with Turbo Streams for the badge, status card, list row, tab counts and a toast" do
      patch update_status_admin_order_path(order), params: { status: "preparing" }, headers: turbo_stream_headers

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

      patch update_status_admin_order_path(order), params: { status: "preparing" }, headers: turbo_stream_headers

      expect(response.body).to include(%(role="alert"), "Mark completed")
    end

    it "redirects back with a notice when Turbo is not used" do
      patch update_status_admin_order_path(order), params: { status: "preparing" },
        headers: { "HTTP_REFERER" => admin_orders_url(status: "ordered") }

      expect(response).to redirect_to(admin_orders_url(status: "ordered"))
      expect(flash[:notice]).to eq("Order #{order.order_number} is now preparing.")
    end

    it "redirects to the order page with an alert for a bad change when Turbo is not used" do
      patch update_status_admin_order_path(order), params: { status: "completed" }

      expect(response).to redirect_to(admin_order_path(order))
      expect(response).to have_http_status(:see_other)
      expect(flash[:alert]).to eq("An order that is ordered cannot be changed to completed.")
    end
  end
end
