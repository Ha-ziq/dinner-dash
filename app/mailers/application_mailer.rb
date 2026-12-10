class ApplicationMailer < ActionMailer::Base
  default from: Rails.configuration.x.dinner_dash.mailer_from
  layout "mailer"
  # email_style for the inline styles of the layout and every email (Devise's included).
  helper :mailer
end
