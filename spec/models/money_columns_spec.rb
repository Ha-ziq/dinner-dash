require "rails_helper"

# A 4-byte integer stops at 2,147,483,647 cents ($21,474,836.47). Amounts above it are written straight
# to the database (update_columns skips validations), as a raised limit or a large order would.
RSpec.describe "Money columns" do
  let(:above_integer_max) { 3_000_000_000 }
  let!(:order) { create(:order, :with_items) }

  it "are 8-byte integers in every table" do
    money_columns = { Item => %w[price_cents], OrderItem => %w[unit_price_cents line_total_cents],
                      Order => %w[subtotal_cents delivery_fee_cents total_cents] }

    money_columns.each do |model, columns|
      columns.each do |column|
        expect(model.columns_hash[column]).to have_attributes(type: :integer, limit: 8), "#{model.table_name}.#{column}"
      end
    end
  end

  it "store an order total above $21,474,836.47" do
    fee = order.delivery_fee_cents
    order.update_columns(subtotal_cents: above_integer_max, total_cents: above_integer_max + fee)

    expect(order.reload.total_cents).to eq(above_integer_max + fee)
  end

  it "store a line total above $21,474,836.47 and still check it against price times quantity" do
    line = order.order_items.first
    line.update_columns(unit_price_cents: 200_000_000, quantity: 20, line_total_cents: 4_000_000_000)

    expect(line.reload.line_total_cents).to eq(4_000_000_000)
    expect { line.update_columns(line_total_cents: 4_000_000_001) }
      .to raise_error(ActiveRecord::StatementInvalid, /order_items_line_total_consistent/)
  end
end
