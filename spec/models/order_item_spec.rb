require "rails_helper"

RSpec.describe OrderItem do
  subject(:order_item) { build(:order_item) }

  it { is_expected.to belong_to(:order) }
  it { is_expected.to belong_to(:item) }
  it { is_expected.to validate_presence_of(:item_name) }
  it { is_expected.to validate_numericality_of(:unit_price_cents).only_integer.is_greater_than(0) }
  it { is_expected.to validate_numericality_of(:quantity).only_integer.is_greater_than(0) }

  it "needs a line total equal to the unit price times the quantity" do
    order_item.line_total_cents += 1

    expect(order_item).not_to be_valid
    expect(order_item.errors[:line_total_cents]).to include("must equal the unit price times the quantity")
  end

  it "copies the item's current name and price from a cart line" do
    item = create(:item, name: "Tomato Soup", price: "5.00")
    cart_line = build(:cart_item, item:, quantity: 3)

    snapshot = described_class.snapshot_of(cart_line)

    expect(snapshot).to have_attributes(item:, item_name: "Tomato Soup", unit_price_cents: 500, quantity: 3,
      line_total_cents: 1_500)
  end

  it "keeps its snapshot when the menu item changes later" do
    order = create(:order, :with_items, items_count: 1)
    order_item = order.order_items.first

    order_item.item.update!(name: "New name", price: "99.00")

    expect(order_item.reload).to have_attributes(item_name: order_item.item_name, unit_price_cents: 1_250)
  end

  # The database itself refuses a second line for the same item, even when validations are skipped.
  it "cannot repeat an item within one order in the database" do
    order = create(:order, :with_items, items_count: 1)
    line = order.order_items.first
    repeat = line.dup.tap { |copy| copy.quantity = 2; copy.line_total_cents = copy.unit_price_cents * 2 }

    expect { repeat.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "does not let an ordered item be deleted from the database" do
    order = create(:order, :with_items, items_count: 1)

    item = order.order_items.first.item
    # Its category links go first, so the only thing left holding the item is the order line.
    item.categorizations.delete_all

    expect { item.delete }.to raise_error(ActiveRecord::StatementInvalid, /RestrictViolation/)
  end
end
