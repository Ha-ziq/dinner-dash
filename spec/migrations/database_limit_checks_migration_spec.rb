require "rails_helper"
require Rails.root.join("db/migrate/20261217160000_add_upper_limit_checks_to_items_and_cart_items")
require Rails.root.join("db/migrate/20261217160001_add_length_checks_to_text_columns")

# PostgreSQL runs schema changes inside the test transaction, so they are rolled back afterwards.
RSpec.describe "Database limit checks" do
  let(:upper_limits) { AddUpperLimitChecksToItemsAndCartItems.new.tap { |m| m.verbose = false } }
  let(:lengths) { AddLengthChecksToTextColumns.new.tap { |m| m.verbose = false } }
  let(:added) do
    %w[items_price_cents_within_limit cart_items_quantity_within_limit] +
      AddLengthChecksToTextColumns::CHECKS.values.flat_map(&:keys)
  end

  def check_names
    %i[items cart_items categories orders].flat_map do |table|
      ActiveRecord::Base.connection.check_constraints(table).map(&:name)
    end
  end

  it "removes the 12 checks on rollback and adds them back" do
    expect(added.size).to eq(12)
    expect(check_names).to include(*added)

    lengths.migrate(:down)
    upper_limits.migrate(:down)
    expect(check_names & added).to be_empty

    upper_limits.migrate(:up)
    lengths.migrate(:up)
    expect(check_names).to include(*added)
  end
end
