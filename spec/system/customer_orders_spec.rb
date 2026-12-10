require "rails_helper"

RSpec.describe "Customer orders", type: :system do
  before { driven_by(:rack_test) }

  let!(:soup) { create(:item, name: "Tomato Soup", price: "5.00") }
  let(:user) { create(:user, name: "Sam Customer") }

  it "places an order, finds it in My orders and cancels it" do
    visit new_user_session_path
    fill_in "Email", with: user.email
    fill_in "Password", with: "password123"
    click_button "Log in"

    visit item_path(soup)
    click_button "Add to cart"
    visit new_checkout_path
    choose "Pickup"
    fill_in "Phone", with: "555 010 2030"
    click_button "Place order"
    order = Order.last

    within("header") { click_link "My orders" }
    expect(page).to have_css("h1", text: "My orders")
    expect(page).to have_text("1 item")
    click_link order.order_number

    within("[aria-current='step']") { expect(page).to have_text("Ordered") }
    click_button "Cancel order"

    expect(page).to have_current_path(order_path(order))
    expect(page).to have_text("Your order is cancelled.")
    within("[aria-current='step']") { expect(page).to have_text("Cancelled") }
    expect(page).to have_no_button("Cancel order")
    expect(order.reload).to be_cancelled
  end
end
