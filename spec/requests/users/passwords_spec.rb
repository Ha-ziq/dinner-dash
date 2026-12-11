require "rails_helper"

RSpec.describe "Password recovery", type: :request do
  include ActiveJob::TestHelper

  before do
    ActionMailer::Base.deliveries.clear
  end

  it "queues the reset email instead of sending it during the request" do
    user = create(:user)

    expect { post user_password_path, params: { user: { email: user.email } } }
      .to have_enqueued_mail(Devise::Mailer, :reset_password_instructions)
    expect(ActionMailer::Base.deliveries).to be_empty
  end

  it "sends reset instructions and gives a generic response for an existing account" do
    user = create(:user)

    perform_enqueued_jobs { post user_password_path, params: { user: { email: user.email } } }

    expect(ActionMailer::Base.deliveries.last.to).to eq([ user.email ])
    expect(ActionMailer::Base.deliveries.last.subject).to eq("Reset your Dinner Dash password")
    expect(flash[:notice]).to eq(
      "If an account with that email exists, you will receive password reset instructions shortly."
    )
  end

  it "gives the same response when the email is not registered" do
    perform_enqueued_jobs { post user_password_path, params: { user: { email: "unknown@example.test" } } }

    expect(ActionMailer::Base.deliveries).to be_empty
    expect(flash[:notice]).to eq(
      "If an account with that email exists, you will receive password reset instructions shortly."
    )
  end

  it "accepts a valid reset token and updates the password" do
    user = create(:user)
    token = user.send_reset_password_instructions

    put user_password_path, params: {
      user: {
        reset_password_token: token,
        password: "new-password-123",
        password_confirmation: "new-password-123"
      }
    }

    expect(response).to have_http_status(303)
    expect(user.reload.valid_password?("new-password-123")).to be(true)
  end

  it "shows an error when the reset token is invalid" do
    put user_password_path, params: {
      user: {
        reset_password_token: "invalid-token",
        password: "new-password-123",
        password_confirmation: "new-password-123"
      }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Reset password token is invalid")
  end
end
