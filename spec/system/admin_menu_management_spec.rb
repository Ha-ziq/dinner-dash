require "rails_helper"
require "tempfile"

RSpec.describe "Admin menu management", type: :system do
  before { driven_by(:rack_test) }

  it "lets an admin create a category, create an item with an image, and retire it" do
    admin = create(:user, :admin)
    visit new_user_session_path
    fill_in "Email", with: admin.email
    fill_in "Password", with: admin.password
    click_button "Log in"

    visit admin_categories_path
    click_link "Add category"
    fill_in "Name", with: "Starters"
    fill_in "Description", with: "Small plates"
    fill_in "Position", with: 1
    click_button "Create category"

    expect(page).to have_text("Category created.")

    visit admin_items_path
    click_link "Add item"
    fill_in "Name", with: "Tomato Soup"
    select "Starters", from: "Category"
    fill_in "Description", with: "Roasted tomatoes with basil."
    fill_in "Price", with: "6.50"

    Tempfile.create([ "dinner-dash-image", ".png" ]) do |file|
      file.binmode
      file.write(TestImage::PNG_BYTES)
      file.flush
      attach_file "Image", file.path
      click_button "Create item"
    end

    item = Item.find_by!(name: "Tomato Soup")
    expect(item.image).to be_attached
    expect(page).to have_text("Item created.")

    click_button "Retire"

    expect(item.reload).to be_retired
    expect(page).to have_text("Item retired.")
  end
end
