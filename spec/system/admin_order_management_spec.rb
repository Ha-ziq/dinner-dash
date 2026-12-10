require "rails_helper"

RSpec.describe "Admin order management", type: :system do
  before { driven_by(:rack_test) }

  let(:admin) { create(:user, :admin, name: "Alex Admin", email: "admin@example.test") }
  let!(:first_order) { create(:order, :with_items, customer_name: "Robin Buyer", placed_at: 2.hours.ago) }
  let!(:second_order) { create(:order, :with_items, customer_name: "Kim Lee", placed_at: 1.hour.ago) }

  def log_in_as_admin
    visit new_user_session_path
    fill_in "Email", with: admin.email
    fill_in "Password", with: "password123"
    click_button "Log in"
  end

  it "moves an order from ordered to completed" do
    log_in_as_admin
    within("aside") { click_link "Orders" }
    expect(page).to have_css("h1", text: "Orders")

    within("tr", text: first_order.order_number) { click_button "Start preparing" }
    expect(page).to have_text("Order #{first_order.order_number} is now preparing.")
    expect(first_order.reload).to be_preparing

    click_link first_order.order_number
    expect(page).to have_css("h1", text: "Order #{first_order.order_number}")
    within("[aria-current='step']") { expect(page).to have_text("Preparing") }

    click_button "Mark completed"
    expect(page).to have_text("Order #{first_order.order_number} is now completed.")
    within("[aria-current='step']") { expect(page).to have_text("Completed") }
    expect(page).to have_text("Its status can no longer change.")
    expect(first_order.reload).to be_completed
  end

  it "searches for an order and cancels it, then returns to the same list" do
    log_in_as_admin
    visit admin_orders_path
    fill_in "Search orders", with: "kim"
    click_button "Search"
    expect(page).to have_link(second_order.order_number)
    expect(page).to have_no_link(first_order.order_number)

    click_link second_order.order_number
    click_button "Cancel order"
    expect(page).to have_text("Order #{second_order.order_number} is now cancelled.")
    expect(second_order.reload).to be_cancelled
    expect(page).to have_no_button("Start preparing")

    click_link "Back to orders"
    expect(page).to have_field("Search orders", with: "kim")
    within("tr", text: second_order.order_number) { expect(page).to have_text("Cancelled") }
  end
end
