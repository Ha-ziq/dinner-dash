# The models cap these numbers; until now the database only checked "> 0".
# The values must match Item::PRICE_LIMIT_CENTS and max_quantity_per_line (dinner_dash.rb):
# changing either one also needs a migration that replaces its check.
class AddUpperLimitChecksToItemsAndCartItems < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :items, "price_cents <= 1000000", name: "items_price_cents_within_limit"
    add_check_constraint :cart_items, "quantity <= 20", name: "cart_items_quantity_within_limit"
  end
end
