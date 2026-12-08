require "rails_helper"

RSpec.describe "Admin dashboard", type: :request do
  it "sends guests to sign in" do
    get admin_root_path

    expect(response).to redirect_to(new_user_session_path)
  end

  it "redirects customers away with an alert" do
    sign_in create(:user)

    get admin_root_path

    expect(response).to have_http_status(:see_other)
    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to eq("You are not allowed to do that.")
  end

  it "shows the dashboard to admins" do
    sign_in create(:user, :admin)

    get admin_root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Dashboard coming soon.")
    expect(response.body).to include('aria-current="page"')
  end
end
