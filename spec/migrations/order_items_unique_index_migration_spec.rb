require "rails_helper"
require Rails.root.join("db/migrate/20261217130000_add_unique_index_to_order_items_on_order_and_item")

# PostgreSQL runs schema changes inside the test transaction, so they are rolled back afterwards.
RSpec.describe "Unique index on order_items (order_id, item_id)" do
  let(:migration) { AddUniqueIndexToOrderItemsOnOrderAndItem.new.tap { |m| m.verbose = false } }
  let(:connection) { ActiveRecord::Base.connection }

  def order_item_indexes
    connection.indexes(:order_items).to_h { |index| [ index.columns, index.unique ] }
  end

  it "swaps the order_id index for the unique pair and back again" do
    expect(order_item_indexes).to include([ "order_id", "item_id" ] => true)
    expect(order_item_indexes).not_to have_key([ "order_id" ])

    migration.migrate(:down)
    expect(order_item_indexes).to include([ "order_id" ] => false)
    expect(order_item_indexes).not_to have_key([ "order_id", "item_id" ])

    migration.migrate(:up)
    expect(order_item_indexes).to include([ "order_id", "item_id" ] => true)
  end
end
