require "rails_helper"

# The model limits are also CHECK constraints, so a write that skips Rails (update_columns, the
# console, raw SQL) is refused too. Each value is written straight to the database.
RSpec.describe "Database limits" do
  # A failed statement aborts the surrounding transaction in PostgreSQL. A savepoint per attempt
  # rolls back only that attempt, so the next one can run.
  def write(record, **columns)
    record.class.transaction(requires_new: true) { record.update_columns(**columns) }
  end

  def expect_refused(record, check, **columns)
    expect { write(record, **columns) }.to raise_error(ActiveRecord::StatementInvalid, /#{check}/)
  end

  def expect_allowed(record, **columns)
    expect { write(record, **columns) }.not_to raise_error
  end

  describe "upper limits on numbers" do
    it "caps an item's price at the model limit" do
      item = create(:item)

      expect_allowed(item, price_cents: Item::PRICE_LIMIT_CENTS)
      expect_refused(item, "items_price_cents_within_limit", price_cents: Item::PRICE_LIMIT_CENTS + 1)
    end

    it "caps a cart line's quantity at the model limit" do
      line = create(:cart_item)

      expect_allowed(line, quantity: CartItem::MAX_QUANTITY)
      expect_refused(line, "cart_items_quantity_within_limit", quantity: CartItem::MAX_QUANTITY + 1)
    end
  end

  describe "text lengths" do
    let!(:category) { create(:category) }
    let!(:item) { create(:item) }
    let!(:order) { create(:order, :with_items) }

    # record, column, check name, shortest allowed (nil: no minimum), longest allowed
    {
      [ :category, :name, "categories_name_length" ] => [ 2, 40 ],
      [ :item, :name, "items_name_length" ] => [ 2, 80 ],
      [ :item, :description, "items_description_length" ] => [ nil, 500 ],
      [ :order, :customer_name, "orders_customer_name_length" ] => [ 2, 60 ],
      [ :order, :phone, "orders_phone_length" ] => [ 7, 20 ],
      [ :order, :address_line1, "orders_address_line1_length" ] => [ nil, 100 ],
      [ :order, :address_line2, "orders_address_line2_length" ] => [ nil, 100 ],
      [ :order, :city, "orders_city_length" ] => [ nil, 100 ],
      [ :order, :postal_code, "orders_postal_code_length" ] => [ nil, 20 ],
      [ :order, :notes, "orders_notes_length" ] => [ nil, 300 ]
    }.each do |(record_name, column, check), (minimum, maximum)|
      it "limits #{record_name}s.#{column} to #{[ minimum, maximum ].compact.join('..')} characters" do
        record = public_send(record_name)
        # Digits, so the same value also fits the phone column's character rule in the model.
        text = ->(length) { "1" * length }

        expect_allowed(record, column => text.call(maximum))
        expect_refused(record, check, column => text.call(maximum + 1))
        next unless minimum

        expect_allowed(record, column => text.call(minimum))
        expect_refused(record, check, column => text.call(minimum - 1))
      end
    end

    it "lets optional text columns stay empty" do
      expect_allowed(item, description: nil)
      expect_allowed(order, address_line2: nil, postal_code: nil, notes: nil)
    end

    # PostgreSQL's char_length and Ruby's String#length both count characters, not bytes.
    it "counts characters the way the model does" do
      name = "é" * 40

      expect(name.length).to eq(40)
      expect(name.bytesize).to eq(80)
      expect_allowed(category, name:)
    end
  end
end
