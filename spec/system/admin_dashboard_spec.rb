require "rails_helper"

RSpec.describe "Admin dashboard", type: :system do
  before { driven_by(:rack_test) }

  let(:admin) { create(:user, :admin, email: "admin@example.test") }

  it "shows today's numbers, switches range and opens the waiting orders" do
    waiting = create(:order, :with_items, placed_at: 1.hour.ago)
    older = create(:order, :with_items, :completed, placed_at: 3.days.ago)

    visit new_user_session_path
    fill_in "Email", with: admin.email
    fill_in "Password", with: "password123"
    click_button "Log in"
    within("aside") { click_link "Dashboard" }

    expect(page).to have_css("h1", text: "Dashboard")
    expect(page).to have_link("Today", class: "bg-ink")
    within("section[aria-labelledby='recent_title']") do
      expect(page).to have_link(waiting.order_number)
      expect(page).to have_link(older.order_number)
    end

    click_link "Last 7 days"
    expect(page).to have_current_path(admin_root_path(range: "7_days"))
    expect(page).to have_css("h2", text: "Day by day")

    click_link "Waiting orders"
    expect(page).to have_css("h1", text: "Orders")
    expect(page).to have_current_path(admin_orders_path(status: "ordered"))
    expect(page).to have_link(waiting.order_number)
    expect(page).to have_no_link(older.order_number)
  end
end
