require "rails_helper"

RSpec.describe "Checkout", type: :system do
  before { driven_by(:rack_test) }

  let!(:soup) { create(:item, name: "Tomato Soup", price: "5.00") }
  let(:user) { create(:user, name: "Sam Customer") }

  def log_in
    fill_in "Email", with: user.email
    fill_in "Password", with: "password123"
    click_button "Log in"
  end

  it "takes a guest from the menu through login to a placed delivery order" do
    visit root_path
    within("article", text: "Tomato Soup") { click_button "Add" }
    find("#cart_link").click
    within("#cart_summary") { click_link "Log in to check out" }
    log_in

    expect(page).to have_current_path(cart_path)
    within("#cart_summary") { click_link "Checkout" }

    expect(page).to have_field("Name", with: "Sam Customer")
    expect(page).to have_checked_field("Delivery")
    within("#checkout_summary") { expect(page).to have_text("$8.00") }
    fill_in "Phone", with: "555 010 2030"
    fill_in "Address line 1", with: "12 Market Street"
    fill_in "City", with: "Springfield"
    fill_in "Notes (optional)", with: "Ring twice"
    click_button "Place order"

    order = Order.last
    expect(page).to have_current_path(order_path(order))
    expect(page).to have_text("Your order is placed. Order #{order.order_number}.")
    expect(page).to have_css("h1", text: "Order #{order.order_number}")
    expect(page).to have_text("Ordered")
    expect(page).to have_text("12 Market Street")
    expect(page).to have_text("$8.00")
    expect(page).to have_css("#cart_link[aria-label='Cart, 0 items']")
  end

  it "lets a logged in customer place a pickup order and fix a mistake first" do
    visit new_user_session_path
    log_in
    visit item_path(soup)
    fill_in "Quantity", with: "2"
    click_button "Add to cart"
    visit new_checkout_path

    choose "Pickup"
    click_button "Place order"

    expect(page).to have_text("Phone can't be blank")
    expect(page).to have_checked_field("Pickup")
    fill_in "Phone", with: "555 010 2030"
    click_button "Place order"

    expect(page).to have_text("Your order is placed.")
    expect(page).to have_text("Collect from")
    expect(Order.last).to have_attributes(fulfillment_type: "pickup", total_cents: 1_000, address_line1: nil)
  end
end
