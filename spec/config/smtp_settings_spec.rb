require "rails_helper"
require "mail" # Action Mailer loads it only when it first sends

# Asks the mail gem itself how it would connect with the app's settings, so a change back to
# enable_starttls_auto (which carries on unencrypted if STARTTLS is stripped) fails here.
RSpec.describe "SMTP settings" do
  let(:settings) { Rails.application.config.action_mailer.smtp_settings }
  let(:delivery) { Mail::SMTP.new(settings) }

  it "always switches to TLS before logging in, or stops" do
    expect(delivery.send(:smtp_starttls)).to eq(:always)
    expect(settings).not_to have_key(:enable_starttls_auto)
  end

  it "does not turn off the server certificate check" do
    expect(settings).not_to have_key(:openssl_verify_mode)
    expect(Net::SMTP.new(settings[:address], settings[:port]).tls_verify).to be(true)
  end

  it "uses port 587 (STARTTLS) unless SMTP_PORT says otherwise" do
    expect(settings[:port]).to eq((ENV["SMTP_PORT"].presence || "587").to_i)
  end
end
