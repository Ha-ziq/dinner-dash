# Rack::Attack runs as middleware before the Rails router, so one file throttles every endpoint,
# Devise's own controllers included (feature 15). Counters live in Rails.cache: Solid Cache in
# production (shared by every app process), memory in development, null in tests (specs that
# test throttling switch to a memory store). Behind kamal-proxy, request.ip is the visitor's IP
# because the proxy sits on a private network that Rack trusts for X-Forwarded-For.
class Rack::Attack
  LOGIN_PATH = "/users/sign_in".freeze
  # Each of these sends an email: sign up, password reset, confirmation, unlock.
  EMAIL_SENDING_PATHS = %w[/users /users/password /users/confirmation /users/unlock].freeze

  # Slows password guessing from one machine.
  throttle("logins/ip", limit: 5, period: 20.seconds) do |request|
    request.ip if request.post? && request.path == LOGIN_PATH
  end

  # Slows guessing one account's password from many machines.
  throttle("logins/email", limit: 5, period: 1.minute) do |request|
    if request.post? && request.path == LOGIN_PATH
      request.params.dig("user", "email").to_s.strip.downcase.presence
    end
  end

  # Stops one machine from flooding people's inboxes.
  throttle("emails/ip", limit: 5, period: 1.hour) do |request|
    request.ip if request.post? && EMAIL_SENDING_PATHS.include?(request.path)
  end

  # Stops many machines from flooding one person's inbox.
  throttle("emails/email", limit: 3, period: 1.hour) do |request|
    if request.post? && EMAIL_SENDING_PATHS.include?(request.path)
      request.params.dig("user", "email").to_s.strip.downcase.presence
    end
  end

  # A general ceiling. /up is the health check kamal-proxy calls; assets are cheap files.
  throttle("requests/ip", limit: 300, period: 5.minutes) do |request|
    request.ip unless request.path == "/up" || request.path.start_with?("/assets/")
  end

  TOO_MANY_REQUESTS_PAGE = Rails.public_path.join("429.html").read.freeze
  TURBO_STREAM = "text/vnd.turbo-stream.html".freeze
  # public/429.html is one static file with an inline <style> and no scripts. Rails adds its policy
  # only when a response has none, so this one is used: inline styles and nothing else.
  STATIC_PAGE_POLICY = "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; " \
                       "form-action 'none'; frame-ancestors 'none'".freeze

  self.throttled_responder = lambda do |request|
    match_data = request.env["rack.attack.match_data"]
    retry_after = match_data[:period] - (match_data[:epoch_time] % match_data[:period])
    headers = { "retry-after" => retry_after.to_s }

    # A Turbo form submit gets a toast on the page it is on. The static page would make Turbo
    # reload the form (its head has no app assets), and the message would never be seen.
    if request.get_header("HTTP_ACCEPT").to_s.include?(TURBO_STREAM)
      body = ApplicationController.render(partial: "shared/too_many_requests", formats: [ :turbo_stream ],
        locals: { retry_after: retry_after.seconds })
      [ 429, headers.merge("content-type" => "#{TURBO_STREAM}; charset=utf-8"), [ body ] ]
    else
      [ 429, headers.merge("content-type" => "text/html; charset=utf-8", "content-security-policy" => STATIC_PAGE_POLICY),
        [ TOO_MANY_REQUESTS_PAGE ] ]
    end
  end
end
