# Every text column with a length rule in its model now has the same rule in the database, like
# users_name_length. Columns without a model limit stay unlimited. char_length counts characters
# the way Ruby's String#length does, and a NULL value passes (optional fields may be empty).
# Changing a limit in a model also needs a migration that replaces its check.
class AddLengthChecksToTextColumns < ActiveRecord::Migration[8.1]
  CHECKS = {
    categories: { "categories_name_length" => "char_length(name) BETWEEN 2 AND 40" },
    items: {
      "items_name_length" => "char_length(name) BETWEEN 2 AND 80",
      "items_description_length" => "char_length(description) <= 500"
    },
    orders: {
      "orders_customer_name_length" => "char_length(customer_name) BETWEEN 2 AND 60",
      "orders_phone_length" => "char_length(phone) BETWEEN 7 AND 20",
      "orders_address_line1_length" => "char_length(address_line1) <= 100",
      "orders_address_line2_length" => "char_length(address_line2) <= 100",
      "orders_city_length" => "char_length(city) <= 100",
      "orders_postal_code_length" => "char_length(postal_code) <= 20",
      "orders_notes_length" => "char_length(notes) <= 300"
    }
  }.freeze

  def change
    CHECKS.each do |table, checks|
      checks.each { |name, expression| add_check_constraint table, expression, name: }
    end
  end
end
