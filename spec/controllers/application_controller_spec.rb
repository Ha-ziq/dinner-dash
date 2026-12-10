require "rails_helper"

RSpec.describe MenuController, type: :controller do
  include Devise::Test::ControllerHelpers

  before do
    request.env["devise.mapping"] = Devise.mappings[:user]
  end

  it "renders the custom 404 page for a missing record" do
    allow(controller).to receive(:index).and_raise(ActiveRecord::RecordNotFound)

    get :index

    expect(response).to have_http_status(:not_found)
    expect(response.body).to include("Page not found")
    expect(response.body).to include('href="/"')
  end

  it "sends guests to sign in when authorization fails" do
    allow(controller).to receive(:index).and_raise(Pundit::NotAuthorizedError)

    get :index

    expect(response).to have_http_status(:see_other)
    expect(response).to redirect_to(new_user_session_path)
    expect(flash[:alert]).to eq("Please log in to continue.")
  end

  it "sends signed-in users back or to the menu page when authorization fails" do
    sign_in create(:user)
    allow(controller).to receive(:index).and_raise(Pundit::NotAuthorizedError)

    get :index

    expect(response).to have_http_status(:see_other)
    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to eq("You are not allowed to do that.")
  end

  it "sends signed-in users back to the page they came from" do
    sign_in create(:user)
    allow(controller).to receive(:index).and_raise(Pundit::NotAuthorizedError)
    request.env["HTTP_REFERER"] = "http://test.host/orders"

    get :index

    expect(response).to redirect_to("http://test.host/orders")
    expect(flash[:alert]).to eq("You are not allowed to do that.")
  end

  it "sends signed-in users to the menu, not back to the login or sign up form" do
    sign_in create(:user)
    allow(controller).to receive(:index).and_raise(Pundit::NotAuthorizedError)

    [ "http://test.host/users/sign_in", "http://test.host/users/sign_up" ].each do |referer|
      request.env["HTTP_REFERER"] = referer
      get :index

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You are not allowed to do that.")
    end
  end

  it "ignores a referer that is not a valid URL" do
    sign_in create(:user)
    allow(controller).to receive(:index).and_raise(Pundit::NotAuthorizedError)
    request.env["HTTP_REFERER"] = "http://bad host/<>"

    get :index

    expect(response).to have_http_status(:see_other)
    expect(flash[:alert]).to eq("You are not allowed to do that.")
  end
end
