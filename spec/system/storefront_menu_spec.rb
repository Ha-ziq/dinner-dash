require "rails_helper"

RSpec.describe "Storefront menu", type: :system do
  before { driven_by(:rack_test) }

  it "lets a guest filter by category, search, and open an item" do
    starters = create(:category, name: "Starters", position: 1)
    mains = create(:category, name: "Mains", position: 2)
    create(:item, category: starters, name: "Tomato Soup")
    create(:item, category: mains, name: "Roast Chicken", description: "Herb roasted with lemon.")
    create(:item, category: mains, name: "Beef Burger")

    visit root_path
    expect(page).to have_css("h1", text: "Menu")
    expect(page).to have_text("Tomato Soup")

    choose "Mains"
    click_button "Search"
    expect(page).to have_text("Roast Chicken")
    expect(page).to have_no_text("Tomato Soup")

    fill_in "Search", with: "lemon"
    click_button "Search"
    expect(page).to have_text("1 item for 'lemon'")
    expect(page).to have_no_text("Beef Burger")

    click_link "Roast Chicken"
    expect(page).to have_css("h1", text: "Roast Chicken")
    expect(page).to have_text("Herb roasted with lemon.")
    expect(page).to have_link("Mains")
  end
end
