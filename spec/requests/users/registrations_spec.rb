require "rails_helper"

RSpec.describe "User registration and account settings", type: :request do
  let(:attributes) { attributes_for(:user) }

  describe "POST /users" do
    it "creates a customer and welcomes them by first name" do
      expect do
        post user_registration_path, params: { user: attributes }
      end.to change(User, :count).by(1)

      expect(response).to have_http_status(303)
      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to eq(
        "Welcome, Taylor. Your account is ready. We sent a link to #{attributes[:email]} to confirm it."
      )
      expect(User.last).to be_customer
    end

    it "signs the new customer in unconfirmed and queues one confirmation email" do
      expect { post user_registration_path, params: { user: attributes } }
        .to have_enqueued_mail(Devise::Mailer, :confirmation_instructions).once

      user = User.find_by!(email: attributes[:email])
      expect(user).not_to be_confirmed
      expect(user.confirmation_token).to be_present
      expect(controller.current_user).to eq(user)
    end

    it "renders field errors and keeps non-password values when invalid" do
      post user_registration_path, params: { user: attributes.merge(name: "") }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(CGI.escapeHTML("Name can't be blank"))
      expect(response.body).to include(CGI.escapeHTML(attributes[:email]))
    end

    it "rejects duplicate email addresses regardless of case" do
      create(:user, email: attributes[:email].downcase)

      post user_registration_path, params: { user: attributes.merge(email: attributes[:email].upcase) }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Email has already been taken")
    end

    it "ignores a submitted admin role" do
      post user_registration_path, params: { user: attributes.merge(role: "1") }

      expect(User.last).to be_customer
    end
  end

  describe "account settings" do
    let(:user) { create(:user) }

    it "requires a signed-in user" do
      get edit_user_registration_path

      expect(response).to have_http_status(:found)
      expect(response).to redirect_to(new_user_session_path)
    end

    it "updates the name and keeps a new email waiting until it is confirmed" do
      sign_in user
      old_email = user.email

      expect do
        patch user_registration_path, params: {
          user: { name: "Taylor Updated", email: "updated@example.test", current_password: user.password }
        }
      end.to have_enqueued_mail(Devise::Mailer, :confirmation_instructions)
        .with(user, a_kind_of(String), { to: "updated@example.test" }).once

      expect(response).to have_http_status(303)
      expect(flash[:notice]).to eq("Account updated. We sent a link to updated@example.test to confirm the change.")
      expect(user.reload).to have_attributes(name: "Taylor Updated", email: old_email,
        unconfirmed_email: "updated@example.test")
      expect(user).to be_confirmed
    end

    it "updates only the name without asking for any confirmation" do
      sign_in user

      expect do
        patch user_registration_path, params: { user: { name: "Taylor Updated", current_password: user.password } }
      end.not_to have_enqueued_mail

      expect(flash[:notice]).to eq("Your account has been updated successfully.")
      expect(user.reload.unconfirmed_email).to be_nil
    end

    it "shows a waiting note for a pending email change" do
      user.update!(email: "pending@example.test")
      sign_in user

      get edit_user_registration_path

      expect(response.body).to include("Waiting for confirmation of", "pending@example.test",
        "Until then we keep using #{user.reload.email}.")
      expect(response.body).not_to include("Your email is not confirmed yet.")
    end

    it "shows an unconfirmed customer a note and a resend button" do
      sign_in create(:user, :unconfirmed)

      get edit_user_registration_path

      expect(response.body).to include("Your email is not confirmed yet.", "Resend confirmation email")
    end

    it "does not update account details without the current password" do
      sign_in user

      patch user_registration_path, params: {
        user: { name: "Changed Name", email: "changed@example.test" }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload).to have_attributes(name: "Taylor Customer", email: user.email)
    end

    it "does not allow account settings to change the role" do
      sign_in user

      patch user_registration_path, params: {
        user: { name: user.name, email: user.email, current_password: user.password, role: "1" }
      }

      expect(user.reload).to be_customer
    end
  end
end
