require "rails_helper"

RSpec.describe "Devise confirmation email" do
  def bodies(mail)
    [ mail.html_part.body.decoded, mail.text_part.body.decoded ]
  end

  it "asks a new customer to confirm, with a working link, in both parts" do
    user = create(:user, :unconfirmed, name: "Nia Guest", email: "nia@example.test")
    mail = Devise::Mailer.confirmation_instructions(user, user.confirmation_token)

    expect(mail.to).to eq([ "nia@example.test" ])
    expect(mail.from).to eq([ Rails.configuration.x.dinner_dash.mailer_from ])
    expect(mail.subject).to eq("Confirm your Dinner Dash email")
    expect(mail).to be_multipart
    bodies(mail).each do |body|
      expect(body).to include("Confirm your email", "Hello Nia Guest", "nia@example.test", "3 days",
        "http://example.com/users/confirmation?confirmation_token=#{user.confirmation_token}")
      expect(body).not_to include("new email address")
    end
  end

  it "goes to the new address and says so when the email is being changed" do
    user = create(:user, email: "old@example.test")
    user.update!(email: "new@example.test")
    user.reload
    mail = Devise::Mailer.confirmation_instructions(user, user.confirmation_token, { to: user.unconfirmed_email })

    expect(mail.to).to eq([ "new@example.test" ])
    bodies(mail).each do |body|
      expect(body).to include("Confirm your new email address", "new@example.test", "we keep using your old one")
    end
  end
end
