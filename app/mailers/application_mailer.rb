class ApplicationMailer < ActionMailer::Base
  default from: Rails.configuration.x.dinner_dash.mailer_from
  layout "mailer"
end
