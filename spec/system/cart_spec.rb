require "rails_helper"

RSpec.describe "Cart", type: :system do
  before { driven_by(:rack_test) }

  it "keeps a guest's items through login and merges them with the customer's existing cart" do
    category = create(:category, name: "Mains")
    soup = create(:item, category:, name: "Tomato Soup", price: "5.00")
    create(:item, category:, name: "Beef Burger", price: "12.50")
    user = create(:user)
    create(:cart, :for_user, user:).add_item(soup, 1)

    visit root_path
    within("article", text: "Beef Burger") { click_button "Add" }
    expect(page).to have_text("Added to cart.")

    click_link "Tomato Soup"
    fill_in "Quantity", with: "2"
    click_button "Add to cart"
    expect(page).to have_css("#cart_link[aria-label='Cart, 3 items']")

    find("#cart_link").click
    expect(page).to have_field("Quantity of Tomato Soup", with: "2")
    within("#cart_summary") { click_link "Log in to check out" }

    fill_in "Email", with: user.email
    fill_in "Password", with: "password123"
    click_button "Log in"

    expect(page).to have_current_path(cart_path)
    expect(page).to have_field("Quantity of Tomato Soup", with: "3")
    expect(page).to have_field("Quantity of Beef Burger", with: "1")
    within("#cart_summary") { expect(page).to have_text("$27.50") }
    expect(page).to have_css("#cart_link[aria-label='Cart, 4 items']")
  end

  it "lets a guest remove items until the cart is empty" do
    create(:item, name: "Tomato Soup")

    visit root_path
    within("article", text: "Tomato Soup") { click_button "Add" }
    find("#cart_link").click
    click_button "Remove"

    expect(page).to have_text("Removed from cart.")
    expect(page).to have_text("Your cart is empty.")
    expect(page).to have_link("Browse the menu", href: root_path)
  end
end
