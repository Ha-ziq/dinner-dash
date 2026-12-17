require "rails_helper"
require Rails.root.join("db/migrate/20261217100001_backfill_categorizations")
require Rails.root.join("db/migrate/20261217100003_remove_category_id_from_items")

# PostgreSQL runs schema changes inside the test transaction, so they are rolled back afterwards.
RSpec.describe "Moving item categories into categorizations" do
  let(:backfill) { BackfillCategorizations.new.tap { |m| m.verbose = false } }
  let(:remove_column) { RemoveCategoryIdFromItems.new.tap { |m| m.verbose = false } }

  after { Item.reset_column_information }

  def category_id_column_of(item)
    Item.connection.select_value(Item.sanitize_sql_array([ "SELECT category_id FROM items WHERE id = ?", item.id ]))
  end

  it "keeps every item's category through a rollback and a new migrate" do
    first = create(:category, position: 1)
    second = create(:category, position: 2)
    item = create(:item, categories: [ second, first ])

    # Rolling back gives the item one category again: its first by position.
    remove_column.migrate(:down)
    expect(category_id_column_of(item)).to eq(first.id)
    backfill.migrate(:down)
    expect(Categorization.count).to eq(0)

    # Migrating again turns that column back into a link.
    backfill.migrate(:up)
    remove_column.migrate(:up)
    Item.reset_column_information

    expect(item.reload.categories).to eq([ first ])
    expect(Item.column_names).not_to include("category_id")
  end
end
