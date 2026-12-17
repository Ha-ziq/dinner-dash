Rails.configuration.x.dinner_dash.restaurant_name = "Dinner Dash"
Rails.configuration.x.dinner_dash.currency_symbol = "$"
Rails.configuration.x.dinner_dash.delivery_fee_cents = 300
# Also the database check cart_items_quantity_within_limit: changing it needs a migration too.
Rails.configuration.x.dinner_dash.max_quantity_per_line = 20
Rails.configuration.x.dinner_dash.max_cart_lines = 30
Rails.configuration.x.dinner_dash.guest_cart_expiry_days = 30
# Gmail only sends from its own account, so a server using Gmail sets
# MAILER_FROM="Dinner Dash <your.address@gmail.com>".
# presence: an empty MAILER_FROM= line in .env counts as not set.
Rails.configuration.x.dinner_dash.mailer_from = ENV["MAILER_FROM"].presence || "orders@dinnerdash.example"
