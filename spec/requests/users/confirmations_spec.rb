require "rails_helper"

RSpec.describe "Email confirmation", type: :request do
  let(:user) { create(:user, :unconfirmed) }
  let(:paranoid_notice) { "If that email belongs to an account that still needs confirming, we sent a new link. It works for 3 days." }

  # Devise stores only a digest-free token, so the raw token is the stored one.
  def confirm(token)
    get user_confirmation_path(confirmation_token: token)
  end

  describe "GET /users/confirmation" do
    it "confirms a signed-out user and sends them to log in" do
      confirm(user.confirmation_token)

      expect(user.reload).to be_confirmed
      expect(response).to redirect_to(new_user_session_path)
      expect(response).to have_http_status(:see_other)
      expect(flash[:notice]).to eq("Your email is confirmed. You can now place orders.")
    end

    it "confirms a signed-in user and sends them to the home page" do
      sign_in user

      confirm(user.confirmation_token)

      expect(user.reload).to be_confirmed
      expect(response).to redirect_to(root_path)
    end

    it "treats a second click on the same link as already done, not as an error" do
      confirm(user.confirmation_token)
      confirm(user.reload.confirmation_token)

      expect(response).to redirect_to(new_user_session_path)
      expect(flash[:notice]).to eq("Your email is already confirmed.")
    end

    it "explains an expired link and offers a new one" do
      user.update_column(:confirmation_sent_at, 4.days.ago)

      confirm(user.confirmation_token)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("This link has expired. Request a new one below.", "Send link")
      expect(user.reload).not_to be_confirmed
    end

    it "accepts a link that is just inside the 3 days" do
      user.update_column(:confirmation_sent_at, 71.hours.ago)

      confirm(user.confirmation_token)

      expect(user.reload).to be_confirmed
    end

    it "explains an unknown or missing token without crashing" do
      [ "not-a-real-token", "" ].each do |token|
        confirm(token)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("This link is not valid. Request a new one below.")
      end
    end

    it "moves a confirmed new email into place" do
      confirmed = create(:user, email: "old@example.test")
      confirmed.update!(email: "new@example.test")

      confirm(confirmed.reload.confirmation_token)

      expect(confirmed.reload).to have_attributes(email: "new@example.test", unconfirmed_email: nil)
    end

    it "keeps the old email when the new one was taken in the meantime" do
      changer = create(:user, email: "old@example.test")
      changer.update!(email: "wanted@example.test")
      create(:user, email: "wanted@example.test")

      confirm(changer.reload.confirmation_token)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("That email address is already used by another account")
      expect(response.body).to include('value="old@example.test"')
      expect(changer.reload.email).to eq("old@example.test")
    end
  end

  describe "POST /users/confirmation" do
    it "sends a signed-out user a new link and returns them to log in" do
      old_token = user.confirmation_token

      expect { post user_confirmation_path, params: { user: { email: user.email } } }
        .to have_enqueued_mail(Devise::Mailer, :confirmation_instructions).once

      expect(response).to redirect_to(new_user_session_path)
      expect(flash[:notice]).to eq(paranoid_notice)
      expect(user.reload.confirmation_token).not_to eq(old_token)
      confirm(old_token)
      expect(response.body).to include("This link is not valid.")
    end

    it "gives the same answer for an unknown email and sends nothing" do
      expect { post user_confirmation_path, params: { user: { email: "nobody@example.test" } } }
        .not_to have_enqueued_mail

      expect(flash[:notice]).to eq(paranoid_notice)
    end

    it "sends nothing for an account that is already confirmed" do
      expect { post user_confirmation_path, params: { user: { email: create(:user).email } } }
        .not_to have_enqueued_mail
    end

    it "returns a signed-in user to the cart or account settings" do
      sign_in user

      post user_confirmation_path, params: { user: { email: user.email }, return_to: "/cart" }
      expect(response).to redirect_to(cart_path)

      post user_confirmation_path, params: { user: { email: user.email }, return_to: "/users/edit" }
      expect(response).to redirect_to(edit_user_registration_path)
    end

    it "never sends a signed-in user to another site or page" do
      sign_in user

      [ "https://evil.example", "//evil.example", "/admin", nil ].each do |return_to|
        post user_confirmation_path, params: { user: { email: user.email }, return_to: }
        expect(response).to redirect_to(root_path)
      end
    end

    it "sends a pending email change link to the new address" do
      changer = create(:user)
      changer.update!(email: "new@example.test")

      expect { post user_confirmation_path, params: { user: { email: changer.email } } }
        .to have_enqueued_mail(Devise::Mailer, :confirmation_instructions)
        .with(changer, a_kind_of(String), { to: "new@example.test" })
    end
  end

  it "links the log in page to the resend page" do
    get new_user_session_path

    expect(response.body).to include("Didn&#39;t get the confirmation email?", new_user_confirmation_path)
  end

  it "shows the resend page to guests" do
    get new_user_confirmation_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Confirm your email", "Send link")
  end
end
