require "rails_helper"

RSpec.describe "User sessions", type: :request do
  let(:user) { create(:user) }

  it "signs in and supports remember me" do
    post user_session_path, params: {
      user: { email: user.email, password: user.password, remember_me: "1" }
    }

    expect(response).to have_http_status(303)
    expect(response).to redirect_to(root_path)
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
