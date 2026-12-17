require "rails_helper"

RSpec.describe "Account lock", type: :system do
  include ActiveJob::TestHelper

  before do
    driven_by(:rack_test)
    ActionMailer::Base.deliveries.clear
  end

  it "locks an account after 5 wrong passwords and unlocks it from the email link" do
    create(:user, name: "Sam Customer", email: "sam@example.test")

    perform_enqueued_jobs do
      5.times do
        visit new_user_session_path
        fill_in "Email", with: "sam@example.test"
        fill_in "Password", with: "wrong-password"
        click_button "Log in"
      end
    end

    fill_in "Email", with: "sam@example.test"
    fill_in "Password", with: "password123"
    click_button "Log in"
    expect(page).to have_text("Email or password is wrong.")

    email = ActionMailer::Base.deliveries.last
    expect(email.subject).to eq("Unlock your Dinner Dash account")
    visit email.text_part.body.decoded[%r{http://\S+/users/unlock\?unlock_token=\S+}]
    expect(page).to have_text("Your account is unlocked. You can log in now.")

    fill_in "Email", with: "sam@example.test"
    fill_in "Password", with: "password123"
    click_button "Log in"
    expect(page).to have_button("Sam")
  end
end
