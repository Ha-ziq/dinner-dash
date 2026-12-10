require "rails_helper"

RSpec.describe "Authentication", type: :system do
  before { driven_by(:rack_test) }

  it "lets a customer sign up, log out, and sign in again" do
    visit new_user_registration_path
    fill_in "Name", with: "Taylor Customer"
    fill_in "Email", with: "taylor@example.test"
    fill_in "Password", with: "password123"
    fill_in "Password confirmation", with: "password123"
    click_button "Create account"

    expect(page).to have_text("Welcome, Taylor. Your account is ready.")
    click_button "Log out"

    visit new_user_session_path
    fill_in "Email", with: "taylor@example.test"
    fill_in "Password", with: "password123"
    click_button "Log in"

    expect(page).to have_button("Taylor")
    expect(page).to have_text("Dinner Dash")
  end

  it "tells a customer who logs in on the way to the admin area that it is not allowed" do
    customer = create(:user, email: "kim@example.test")

    visit admin_root_path
    expect(page).to have_current_path(new_user_session_path)
    fill_in "Email", with: customer.email
    fill_in "Password", with: "password123"
    click_button "Log in"

    expect(page).to have_current_path(root_path)
    expect(page).to have_text("You are not allowed to do that.")
    expect(page).to have_no_text("You are already signed in.")
  end
end
