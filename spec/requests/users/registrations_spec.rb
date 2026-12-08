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
      expect(flash[:notice]).to eq("Welcome, Taylor. Your account is ready.")
      expect(User.last).to be_customer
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

    it "updates name and email with the current password" do
      sign_in user

      patch user_registration_path, params: {
        user: { name: "Taylor Updated", email: "updated@example.test", current_password: user.password }
      }

      expect(response).to have_http_status(303)
      expect(user.reload).to have_attributes(name: "Taylor Updated", email: "updated@example.test")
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
