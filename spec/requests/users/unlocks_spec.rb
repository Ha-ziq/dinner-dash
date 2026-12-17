require "rails_helper"

RSpec.describe "Account lock and unlock", type: :request do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }

  def log_in(password)
    post user_session_path, params: { user: { email: user.email, password: password } }
  end

  def lock_account
    5.times { log_in("wrong-password") }
  end

  def unlock_token_from_last_email
    ActionMailer::Base.deliveries.last.text_part.body.decoded[/unlock_token=([^\s"]+)/, 1]
  end

  before { ActionMailer::Base.deliveries.clear }

  describe "logging in" do
    it "locks the account on the 5th wrong password and queues one unlock email" do
      expect { 4.times { log_in("wrong-password") } }.not_to have_enqueued_mail(Devise::Mailer, :unlock_instructions)
      expect { log_in("wrong-password") }.to have_enqueued_mail(Devise::Mailer, :unlock_instructions).once
      expect(user.reload).to be_access_locked
    end

    it "sends no more unlock emails for attempts while locked" do
      lock_account

      expect { 3.times { log_in("wrong-password") } }.not_to have_enqueued_mail(Devise::Mailer, :unlock_instructions)
    end

    it "refuses the correct password while locked, with the usual generic message" do
      lock_account

      log_in(user.password)

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to eq("Email or password is wrong.")
      expect(controller.current_user).to be_nil
    end

    it "forgets earlier failures after a successful login" do
      4.times { log_in("wrong-password") }
      log_in(user.password)

      expect(user.reload.failed_attempts).to eq(0)
    end

    it "lets the correct password in again after 1 hour" do
      lock_account

      travel 61.minutes
      log_in(user.password)

      expect(response).to redirect_to(root_path)
      expect(user.reload).not_to be_access_locked
      expect(user.failed_attempts).to eq(0)
    end

    it "gives an unknown email the same message as a wrong password" do
      post user_session_path, params: { user: { email: "nobody@example.test", password: "wrong-password" } }

      expect(flash[:alert]).to eq("Email or password is wrong.")
    end
  end

  describe "the unlock link" do
    it "unlocks the account and sends the user to log in" do
      perform_enqueued_jobs { lock_account }

      get user_unlock_path(unlock_token: unlock_token_from_last_email)

      expect(response).to redirect_to(new_user_session_path)
      expect(flash[:notice]).to eq("Your account is unlocked. You can log in now.")
      expect(user.reload).not_to be_access_locked

      log_in(user.password)
      expect(response).to redirect_to(root_path)
    end

    it "shows the unlock page with a plain message for an unknown or used token" do
      get user_unlock_path(unlock_token: "not-a-real-token")

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("This link is not valid. Request a new one below.")
    end
  end

  describe "asking for a new unlock link" do
    it "shows the page with its own title" do
      get new_user_unlock_path

      expect(response.body).to include("<title>Unlock your account | Dinner Dash</title>")
    end

    it "emails a locked account" do
      lock_account

      expect { post user_unlock_path, params: { user: { email: user.email } } }
        .to have_enqueued_mail(Devise::Mailer, :unlock_instructions)
      expect(response).to redirect_to(new_user_session_path)
      expect(flash[:notice]).to eq("If that email belongs to a locked account, we sent an unlock link.")
    end

    it "emails nobody for an unlocked or unknown account, with the same message" do
      [ user.email, "nobody@example.test" ].each do |email|
        expect { post user_unlock_path, params: { user: { email: email } } }
          .not_to have_enqueued_mail(Devise::Mailer, :unlock_instructions)
        expect(flash[:notice]).to eq("If that email belongs to a locked account, we sent an unlock link.")
      end
    end
  end

  it "unlocks the account when the user resets their password" do
    lock_account
    token = user.send_reset_password_instructions

    put user_password_path, params: {
      user: { reset_password_token: token, password: "brand-new-pass", password_confirmation: "brand-new-pass" }
    }

    expect(user.reload).not_to be_access_locked
    expect(user.failed_attempts).to eq(0)
  end

  it "links to the unlock page from the log in page" do
    get new_user_session_path

    expect(response.body).to include("Account locked? Get an unlock link", new_user_unlock_path)
  end
end
