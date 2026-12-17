require "rails_helper"
require Rails.root.join("db/migrate/20261217170000_skip_retired_items_in_name_index")

# PostgreSQL runs schema changes inside the test transaction, so they are rolled back afterwards.
RSpec.describe "Leaving retired items out of the item name index" do
  let(:migration) { SkipRetiredItemsInNameIndex.new.tap { |m| m.verbose = false } }

  def name_index
    ActiveRecord::Base.connection.indexes(:items).find { |index| index.columns == "lower((name)::text)" }
  end

  it "swaps the full unique index for a partial one and back" do
    expect(name_index).to have_attributes(name: "index_items_on_lower_name_not_retired", unique: true, where: "(status <> 2)")

    migration.migrate(:down)
    expect(name_index).to have_attributes(name: "index_items_on_lower_name", unique: true, where: nil)

    migration.migrate(:up)
    expect(name_index).to have_attributes(name: "index_items_on_lower_name_not_retired", where: "(status <> 2)")
  end

  it "keeps 2 in the index condition equal to the retired status" do
    expect(Item.statuses[:retired]).to eq(2)
  end
end
