require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
# Action Mailbox, Action Text and Action Cable are not used: not loading them removes their
# public routes (/rails/action_mailbox/..., /cable) from the attack surface.
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
# require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module DinnerDash
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # The restaurant's local time (Pakistan, UTC+5). The database keeps storing UTC;
    # Rails converts to this zone when it shows times and builds dates such as the order number.
    config.time_zone = "Karachi"
    # config.eager_load_paths << Rails.root.join("extras")

    # The email server used when an environment sends real email (production, or development
    # when SMTP_USERNAME is set). Gmail is the default. The login stays outside the repo in ENV
    # (in development it can come from the git-ignored .env file, loaded by the dotenv gem).
    config.action_mailer.smtp_settings = {
      address: ENV["SMTP_ADDRESS"].presence || "smtp.gmail.com",
      port: (ENV["SMTP_PORT"].presence || "587").to_i,
      user_name: ENV["SMTP_USERNAME"],
      password: ENV["SMTP_PASSWORD"],
      authentication: :plain,
      # Always switch to TLS before logging in, or stop: with the old enable_starttls_auto, a network
      # attacker who removed STARTTLS from the server's reply got the password in plain text.
      # net-smtp also checks the server's certificate. Port 587 only: port 465 would need tls: true.
      enable_starttls: true
    }

    # Don't generate system test files.
    config.generators.system_tests = nil
  end
end
