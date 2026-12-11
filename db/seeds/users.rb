# The admin account in every environment, plus a sample customer in development.
# Outside development the admin email and password must come from ADMIN_EMAIL and ADMIN_PASSWORD.
admin_email = ENV["ADMIN_EMAIL"].presence
admin_password = ENV["ADMIN_PASSWORD"].presence

if Rails.env.development?
  development_password = "DinnerDash-Local-2026!"
  admin_email ||= "admin@dinnerdash.test"
  admin_password ||= development_password
elsif admin_email.blank? || admin_password.blank?
  abort "Set ADMIN_EMAIL and ADMIN_PASSWORD before seeding users outside development."
end

admin = User.find_or_initialize_by(email: admin_email.strip.downcase)
admin.name = "Dinner Dash Admin" if admin.new_record?
admin.password = admin_password if admin.new_record?
admin.role = :admin
# Seeded accounts are trusted: confirmed at once, so no confirmation email is sent.
admin.skip_confirmation! unless admin.confirmed?
admin.save!

if Rails.env.development?
  customer = User.find_or_initialize_by(email: "customer@dinnerdash.test")
  if customer.new_record?
    customer.name = "Sample Customer"
    customer.password = development_password
    customer.role = :customer
  end
  customer.skip_confirmation! unless customer.confirmed?
  customer.save! if customer.changed?
end
