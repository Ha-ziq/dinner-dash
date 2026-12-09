require "rails_helper"

RSpec.describe CartItem do
  subject(:cart_item) { build(:cart_item) }

  it { is_expected.to belong_to(:cart) }
  it { is_expected.to belong_to(:item) }

  it "accepts whole quantities from 1 to the maximum per line" do
    expect(cart_item).to allow_values(1, CartItem::MAX_QUANTITY).for(:quantity)
    expect(cart_item).not_to allow_values(0, -1, 1.5, CartItem::MAX_QUANTITY + 1, nil).for(:quantity)
  end

  it "rejects the same item twice in one cart" do
    existing = create(:cart_item)
    duplicate = build(:cart_item, cart: existing.cart, item: existing.item)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:item_id]).to include("has already been taken")
  end

  it "has a unique database index on cart and item" do
    existing = create(:cart_item)
    duplicate = build(:cart_item, cart: existing.cart, item: existing.item)

    expect { duplicate.save(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "has a database check that the quantity is positive" do
    line = create(:cart_item)

    expect { line.update_column(:quantity, 0) }.to raise_error(ActiveRecord::StatementInvalid, /cart_items_quantity_positive/)
  end

  it "computes the line total from the current item price" do
    line = create(:cart_item, quantity: 3, item: create(:item, price: "4.50"))

    expect(line.line_total_cents).to eq(1_350)
    line.item.update!(price: "5.00")
    expect(line.reload.line_total_cents).to eq(1_500)
  end

  it "keeps the cart fresh when a line changes" do
    line = create(:cart_item)
    line.cart.update_column(:updated_at, 10.days.ago)

    line.update!(quantity: 2)

    expect(line.cart.reload.updated_at).to be > 1.minute.ago
  end

  describe "#quantity_after_adding" do
    let(:line) { build(:cart_item, quantity: 4) }

    it "adds and caps at the maximum" do
      expect(line.quantity_after_adding(3)).to eq(7)
      expect(line.quantity_after_adding("2")).to eq(6)
      expect(line.quantity_after_adding(100)).to eq(CartItem::MAX_QUANTITY)
    end

    it "passes bad amounts through so validation rejects them" do
      expect(line.quantity_after_adding(0)).to eq(0)
      expect(line.quantity_after_adding("abc")).to be_nil
      expect(line.quantity_after_adding("010")).to eq(14)
    end
  end
end
