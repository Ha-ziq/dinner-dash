require "rails_helper"

RSpec.describe "Request throttling (Rack::Attack)", type: :request do
  # The test cache is a null store, which counts nothing. These examples count for real.
  around do |example|
    original_store = Rack::Attack.cache.store
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    example.run
  ensure
    Rack::Attack.cache.store = original_store
  end

  # Counters live in fixed time windows. Frozen time keeps every example inside one window.
  before { freeze_time }

  def from_ip(address)
    { "REMOTE_ADDR" => address }
  end

  def log_in(email:, ip: "203.0.113.1")
    post user_session_path, params: { user: { email: email, password: "wrong-password" } }, headers: from_ip(ip)
  end

  def expect_throttled
    expect(response).to have_http_status(:too_many_requests)
    expect(response.headers["retry-after"].to_i).to be_positive
    expect(response.body).to include("Too many requests", "Please wait a moment and try again.")
    # The static page brings its own policy (its inline <style> has no nonce), so Rails adds none.
    expect(response.headers["content-security-policy"]).to start_with("default-src 'none'; style-src 'unsafe-inline'")
    expect(response.headers["content-security-policy-report-only"]).to be_nil
  end

  describe "logins per IP" do
    it "allows 5 attempts in 20 seconds and refuses the 6th" do
      5.times { |number| log_in(email: "person#{number}@example.test") }
      expect(response).to have_http_status(:unprocessable_content)

      log_in(email: "another@example.test")
      expect_throttled
    end

    it "does not hold back other visitors" do
      6.times { |number| log_in(email: "person#{number}@example.test") }

      log_in(email: "someone@example.test", ip: "198.51.100.7")
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "allows logins again once the 20 seconds are over" do
      6.times { |number| log_in(email: "person#{number}@example.test") }

      travel 21.seconds
      log_in(email: "again@example.test")
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  it "answers a throttled Turbo form with a toast, so the user stays on the form and sees why" do
    6.times do |number|
      post user_session_path, params: { user: { email: "person#{number}@example.test", password: "wrong" } },
        headers: from_ip("203.0.113.3").merge("Accept" => "text/vnd.turbo-stream.html, text/html")
    end

    expect(response).to have_http_status(:too_many_requests)
    expect(response.media_type).to eq("text/vnd.turbo-stream.html")
    expect(response.body).to include('<turbo-stream action="append" target="flash_messages">',
      "Too many requests. Please try again in less than a minute.")
  end

  describe "logins per email" do
    it "refuses the 6th attempt on one email in a minute, even from different IPs" do
      5.times { |number| log_in(email: "Target@Example.test ", ip: "192.0.2.#{number + 1}") }

      log_in(email: "target@example.test", ip: "192.0.2.99")
      expect_throttled
    end
  end

  describe "requests that send email" do
    it "allows 5 an hour per IP across sign up, password, confirmation and unlock" do
      # A different address each time, so only the per-IP limit is reached.
      paths = [ user_password_path, user_confirmation_path, user_unlock_path, user_password_path, user_unlock_path ]
      paths.each_with_index do |path, number|
        post path, params: { user: { email: "someone#{number}@example.test" } }, headers: from_ip("203.0.113.5")
        expect(response).to have_http_status(:see_other)
      end

      post user_registration_path, params: { user: { name: "New Person", email: "new@example.test" } },
        headers: from_ip("203.0.113.5")
      expect_throttled
    end

    it "allows 3 an hour to one address, even from different IPs, and ignores letter case" do
      [ user_password_path, user_confirmation_path, user_unlock_path ].each_with_index do |path, number|
        post path, params: { user: { email: "victim@example.test" } }, headers: from_ip("198.51.100.#{number}")
        expect(response).to have_http_status(:see_other)
      end

      post user_password_path, params: { user: { email: " Victim@Example.test " } }, headers: from_ip("198.51.100.9")
      expect_throttled
    end

    it "does not hold back emails to other addresses" do
      3.times { post user_password_path, params: { user: { email: "victim@example.test" } }, headers: from_ip("198.51.100.1") }

      post user_password_path, params: { user: { email: "someone.else@example.test" } }, headers: from_ip("198.51.100.1")
      expect(response).to have_http_status(:see_other)
    end
  end

  describe "all requests" do
    # 300 real requests would take most of a minute, so 299 are counted the way the throttle
    # counts them (name:discriminator) and the last ones are real.
    it "allows 300 requests in 5 minutes per IP and refuses the next" do
      299.times { Rack::Attack.cache.count("requests/ip:203.0.113.9", 5.minutes) }

      get root_path, headers: from_ip("203.0.113.9")
      expect(response).to have_http_status(:ok)

      get root_path, headers: from_ip("203.0.113.9")
      expect_throttled
    end

    it "never throttles the health check" do
      301.times { get "/up", headers: from_ip("203.0.113.10") }

      expect(response).to have_http_status(:ok)
    end
  end
end
