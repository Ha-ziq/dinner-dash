# Be sure to restart your server when you modify this file.

# Configure parameters to be partially matched (e.g. passw matches password) and filtered from the log file.
# Use this to limit dissemination of sensitive information.
# See the ActiveSupport::ParameterFilter documentation for supported notations and behaviors.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc
]

# Checkout's personal details. :address matches address_line1 and address_line2; notes often hold
# gate codes. "user.name" is only the sign-up name: a plain :name would also hide item and category
# names. The same list hides these attributes when a record is inspected, in the console too.
Rails.application.config.filter_parameters += [
  :customer_name, :phone, :address, :city, :postal_code, :notes, "user.name"
]
