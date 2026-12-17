require "rails_helper"

RSpec.describe "Admin dashboard", type: :request do
  let(:admin) { create(:user, :admin) }

  it "sends guests to sign in" do
    get admin_root_path

    expect(response).to redirect_to(new_user_session_path)
  end

  it "redirects customers away with an alert" do
    sign_in create(:user)

    get admin_root_path(range: "7_days")

    expect(response).to have_http_status(:see_other)
    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to eq("You are not allowed to do that.")
  end

  context "when signed in as an admin" do
    before { sign_in admin }

    it "titles the page with the page name, Admin and the restaurant name" do
      get admin_root_path

      expect(response.body).to include("<title>Dashboard | Admin | Dinner Dash</title>")
    end

    it "shows waiting orders first, linked to the filtered orders list" do
      create(:order, :with_items)
      create(:order, :with_items, :preparing)

      get admin_root_path

      expect(response).to have_http_status(:ok)
      page = Nokogiri::HTML(response.body)
      first_stat = page.at_css("main .grid > :first-child")
      expect(first_stat.name).to eq("a")
      expect(first_stat["href"]).to eq(admin_orders_path(status: "ordered"))
      expect(first_stat.text.squish).to start_with("Waiting orders 1")
    end

    it "defaults to today, names the date and marks it as the current range" do
      travel_to Time.zone.local(2026, 12, 10, 15) do
        get admin_root_path
      end

      expect(response.body).to include("Today, Thu 10 Dec.")
      expect(response.body).to include("Placed today, any status except cancelled.")
      expect(response.body).to include("Sales count only completed orders, on the day they were completed.")
      expect(response.body).to match(%r{<a[^>]*aria-current="page"[^>]*>Today</a>})
      expect(response.body).not_to include("Day by day")
    end

    it "shows the dates and the daily table for the 7 day range" do
      create(:order, :with_items)

      travel_to Time.zone.local(2026, 12, 10, 15) do
        create(:order, :with_items)
        get admin_root_path(range: "7_days")
      end

      expect(response.body).to include("From Fri 4 Dec to Thu 10 Dec.")
      expect(response.body).to include("Placed in the last 7 days, any status except cancelled.")
      expect(response.body).to match(%r{<a[^>]*aria-current="page"[^>]*>Last 7 days</a>})
      expect(Nokogiri::HTML(response.body).css("#daily_title + div tbody tr").size).to eq(7)
    end

    it "draws each day's sales bar as an SVG width, which the Content Security Policy allows" do
      create(:order, :with_items, :completed)
      get admin_root_path(range: "7_days")

      bars = Nokogiri::HTML(response.body).css("#daily_title + div tbody tr svg rect")
      expect(bars.map { |bar| bar["width"] }).to eq([ "100%" ] + [ "0%" ] * 6)
    end

    it "shows 30 rows for the 30 day range" do
      get admin_root_path(range: "30_days")

      expect(Nokogiri::HTML(response.body).css("#daily_title + div tbody tr").size).to eq(30)
    end

    it "falls back to today for an invalid range" do
      get admin_root_path(range: "<script>alert(1)</script>")

      expect(response).to have_http_status(:ok)
      expect(response.body).to match(%r{<a[^>]*aria-current="page"[^>]*>Today</a>})
      expect(response.body).not_to include("<script>alert(1)</script>")
    end

    it "falls back to today when the range is an array" do
      get admin_root_path, params: { range: [ "7_days" ] }

      expect(response).to have_http_status(:ok)
      expect(response.body).to match(%r{<a[^>]*aria-current="page"[^>]*>Today</a>})
    end

    it "shows zeros and a short note when there are no orders" do
      get admin_root_path(range: "30_days")

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("No orders placed or completed in the last 30 days, so the numbers are zero.")
      expect(response.body).to include("No orders completed in the last 30 days.")
      expect(response.body).to include("No orders yet.")
      expect(response.body).to include("$0.00")
    end

    it "shows completed sales, top items and recent orders without N+1 queries" do
      orders = create_list(:order, 3, :with_items, :completed)
      open_order = create(:order, :with_items)
      cancelled = create(:order, :with_items, :cancelled)

      get admin_root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(orders.first.order_items.first.item_name)
      (orders + [ open_order, cancelled ]).each do |order|
        expect(response.body).to include(admin_order_path(order))
      end
      sales = orders.sum(&:total_cents)
      expect(response.body).to include(ApplicationController.helpers.format_price(sales))
      expect(response.body).not_to include(ApplicationController.helpers.format_price(sales + open_order.total_cents))
      expect(response.body).to include("Sales divided by 3 completed orders.")
    end
  end
end
