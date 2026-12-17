# A 4-byte integer holds at most 2,147,483,647 cents ($21,474,836.47). Today's limits keep an order
# far below that, but only through settings kept elsewhere (price limit, quantity, cart lines).
# Money is bigint everywhere, so raising one of those limits can never make checkout fail.
class ChangeMoneyColumnsToBigint < ActiveRecord::Migration[8.1]
  MONEY_COLUMNS = {
    items: %i[price_cents],
    order_items: %i[unit_price_cents line_total_cents],
    orders: %i[subtotal_cents delivery_fee_cents total_cents]
  }.freeze

  def up
    each_money_column { |table, column| change_column table, column, :bigint }
  end

  # Fails if a stored amount no longer fits in a 4-byte integer: going back would lose it.
  def down
    each_money_column { |table, column| change_column table, column, :integer }
  end

  private

  def each_money_column(&)
    MONEY_COLUMNS.each { |table, columns| columns.each { |column| yield table, column } }
  end
end
