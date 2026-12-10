require "rails_helper"

RSpec.describe "User sessions", type: :request do
  let(:user) { create(:user) }

  it "titles the login page with the page name and the restaurant name" do
    get new_user_session_path

    expect(response.body).to include("<title>Log in | Dinner Dash</title>")
  end

  it "signs in and supports remember me" do
    post user_session_path, params: {
      user: { email: user.email, password: user.password, remember_me: "1" }
    }

    expect(response).to have_http_status(303)
    expect(response).to redirect_to(root_path)
  end

  it "redirects an admin to the admin dashboard after signing in" do
    admin = create(:user, :admin)

    post user_session_path, params: {
      user: { email: admin.email, password: admin.password }
    }

    expect(response).to have_http_status(303)
    expect(response).to redirect_to(admin_root_path)
  end

  it "returns a customer to a stored location after signing in" do
    get edit_user_registration_path
    user = create(:user)

    post user_session_path, params: {
      user: { email: user.email, password: user.password }
    }

    expect(response).to redirect_to(edit_user_registration_path)
  end

  it "uses a generic message for an incorrect password" do
    post user_session_path, params: {
      user: { email: user.email, password: "incorrect-password" }
    }

    expect(flash[:alert]).to eq("Email or password is wrong.")
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Email or password is wrong.")
  end

  it "logs out with DELETE and redirects to the root page" do
    sign_in user

    delete destroy_user_session_path

    expect(response).to have_http_status(303)
    expect(response).to redirect_to(root_path)
    expect(flash[:notice]).to eq("You are logged out.")
  end
end
