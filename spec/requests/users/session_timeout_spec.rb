require "rails_helper"

# A real POST to log in (not the sign_in helper), so Devise records the time of each request
# in the session exactly as it does for a browser.
RSpec.describe "Session timeout", type: :request do
  let(:user) { create(:user) }

  def log_in(account, remember_me: "0")
    post user_session_path, params: {
      user: { email: account.email, password: account.password, remember_me: remember_me }
    }
  end

  it "keeps a session that is used within 30 minutes" do
    log_in(user)

    travel 29.minutes
    get edit_user_registration_path
    travel 29.minutes
    get edit_user_registration_path

    expect(response).to have_http_status(:ok)
  end

  it "signs out a session idle for more than 30 minutes and asks to log in again" do
    log_in(user)

    travel 31.minutes
    get edit_user_registration_path
    expect(response).to redirect_to(edit_user_registration_path)
    expect(flash[:alert]).to eq("Your session expired. Please log in again.")

    follow_redirect!
    expect(response).to redirect_to(new_user_session_path)
    expect(flash[:alert]).to eq("Your session expired. Please log in again.")
  end

  it "shows a public page signed out, with the message" do
    log_in(user)

    travel 31.minutes
    get root_path
    follow_redirect!

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Your session expired. Please log in again.", "Log in")
    # Devise also sets flash[:timedout] = true. It is a marker, not a message to show.
    expect(response.body).not_to include('<p class="flex-1 pt-px">true</p>')
  end

  it "sends a timed out Turbo Stream request back to its page, never a bare 401" do
    admin = create(:user, :admin)
    order = create(:order, :with_items)
    log_in(admin)

    travel 31.minutes
    patch admin_order_status_path(order), params: { status: "preparing" },
      headers: { "Accept" => "text/vnd.turbo-stream.html, text/html", "Referer" => admin_order_url(order) }

    # Devise's failure app redirects with 302. The browser sends this button as a POST with
    # _method=patch, and a POST answered by 302 is followed with a GET, so Turbo lands on the page.
    expect(response).to redirect_to(admin_order_path(order))
    expect(order.reload).to be_ordered
  end

  describe "with remember me" do
    it "skips the idle timeout" do
      log_in(user, remember_me: "1")

      travel 3.hours
      get edit_user_registration_path

      expect(response).to have_http_status(:ok)
    end

    it "ends after 2 weeks even when the user keeps coming back" do
      log_in(user, remember_me: "1")

      travel 13.days
      get edit_user_registration_path
      expect(response).to have_http_status(:ok)

      travel 2.days
      get edit_user_registration_path
      expect(response).to have_http_status(:redirect)
      follow_redirect!
      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
