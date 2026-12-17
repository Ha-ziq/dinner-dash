require "rails_helper"

RSpec.describe "Devise unlock email" do
  it "tells the owner why the account is locked, with a working link, in both parts" do
    user = create(:user, name: "Nia Guest", email: "nia@example.test")
    mail = Devise::Mailer.unlock_instructions(user, "the-token")

    expect(mail.to).to eq([ "nia@example.test" ])
    expect(mail.from).to eq([ Rails.configuration.x.dinner_dash.mailer_from ])
    expect(mail.subject).to eq("Unlock your Dinner Dash account")
    expect(mail).to be_multipart
    [ mail.html_part.body.decoded, mail.text_part.body.decoded ].each do |body|
      expect(body).to include("Your account is locked", "Hello Nia Guest", "5 wrong passwords",
        "Unlock my account", "about 1 hour", "http://example.com/users/unlock?unlock_token=the-token")
    end
  end
end
