require "rails_helper"
require Rails.root.join("db/migrate/20261217180000_change_money_columns_to_bigint")

# PostgreSQL runs schema changes inside the test transaction, so they are rolled back afterwards.
RSpec.describe "Changing money columns to bigint" do
  let(:migration) { ChangeMoneyColumnsToBigint.new.tap { |m| m.verbose = false } }

  def money_column_types
    connection = ActiveRecord::Base.connection
    ChangeMoneyColumnsToBigint::MONEY_COLUMNS.flat_map do |table, columns|
      columns.map { |column| connection.columns(table).find { |c| c.name == column.to_s }.sql_type }
    end.uniq
  end

  it "widens all six columns and narrows them back" do
    expect(money_column_types).to eq([ "bigint" ])

    migration.migrate(:down)
    expect(money_column_types).to eq([ "integer" ])

    migration.migrate(:up)
    expect(money_column_types).to eq([ "bigint" ])
  end
end
