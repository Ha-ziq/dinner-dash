require "rails_helper"
require Rails.root.join("db/migrate/20261217150000_cascade_cart_items_on_cart_delete")

# PostgreSQL runs schema changes inside the test transaction, so they are rolled back afterwards.
RSpec.describe "Cascading cart_items when a cart is deleted" do
  let(:migration) { CascadeCartItemsOnCartDelete.new.tap { |m| m.verbose = false } }

  def on_delete_of_cart_items_to_carts
    ActiveRecord::Base.connection.foreign_keys(:cart_items).find { |key| key.to_table == "carts" }.on_delete
  end

  it "switches the foreign key to cascade and back" do
    expect(on_delete_of_cart_items_to_carts).to eq(:cascade)

    migration.migrate(:down)
    expect(on_delete_of_cart_items_to_carts).to be_nil

    migration.migrate(:up)
    expect(on_delete_of_cart_items_to_carts).to eq(:cascade)
  end
end
