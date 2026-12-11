require "rails_helper"

RSpec.describe "Checkout", type: :system do
  include ActiveJob::TestHelper

  before do
    driven_by(:rack_test)
    ActionMailer::Base.deliveries.clear
  end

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

  it "lets a guest create an account from the cart, keep the cart and place an order" do
    visit root_path
    within("article", text: "Tomato Soup") { click_button "Add" }
    find("#cart_link").click
    within("#cart_summary") { click_link "Create an account" }

    fill_in "Name", with: "Nia Guest"
    fill_in "Email", with: "nia@example.test"
    fill_in "Password", with: "password123"
    fill_in "Password confirmation", with: "password123"
    perform_enqueued_jobs { click_button "Create account" }

    expect(page).to have_current_path(cart_path)
    expect(page).to have_css("#cart_link[aria-label='Cart, 1 item']")

    # Ordering waits until the email link is clicked.
    within("#cart_summary") do
      expect(page).to have_text("Confirm your email to place an order.")
      expect(page).to have_button("Checkout", disabled: true)
    end
    visit new_checkout_path
    expect(page).to have_current_path(cart_path)
    expect(page).to have_text("Please confirm your email before placing an order.")

    email = ActionMailer::Base.deliveries.last
    expect(email.to).to eq([ "nia@example.test" ])
    visit email.text_part.body.decoded[%r{http://\S+/users/confirmation\?confirmation_token=\S+}]
    expect(page).to have_text("Your email is confirmed. You can now place orders.")

    visit cart_path
    within("#cart_summary") { click_link "Checkout" }
    expect(page).to have_field("Name", with: "Nia Guest")
    choose "Pickup"
    fill_in "Phone", with: "555 010 2030"
    click_button "Place order"

    expect(page).to have_text("Your order is placed.")
    customer = User.find_by!(email: "nia@example.test")
    expect(customer).to be_customer
    expect(customer.orders.sole.order_items.sole.item_name).to eq("Tomato Soup")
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
