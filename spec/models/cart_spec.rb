require "rails_helper"

RSpec.describe Cart do
  subject(:cart) { create(:cart) }

  let(:category) { create(:category) }
  let(:soup) { create(:item, category:, name: "Tomato Soup", price: "5.00") }
  let(:burger) { create(:item, category:, name: "Beef Burger", price: "12.50") }

  it { is_expected.to belong_to(:user).optional }
  # Lines are deleted by the database (ON DELETE CASCADE), see the specs at the end of this file.
  it { is_expected.to have_many(:cart_items) }

  it "needs a user or a guest token" do
    expect(described_class.new).not_to be_valid
    expect(described_class.new(token: "abc")).to be_valid
    expect(described_class.new(user: create(:user))).to be_valid
  end

  it "rejects a cart without a user or a token in the database" do
    expect { described_class.new.save(validate: false) }.to raise_error(ActiveRecord::StatementInvalid, /carts_owner_present/)
  end

  it "allows only one cart per user" do
    user = create(:user)
    create(:cart, :for_user, user:)

    expect(build(:cart, :for_user, user:)).not_to be_valid
    expect { build(:cart, :for_user, user:).save(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  describe "#add_item" do
    it "adds a new line with the given quantity" do
      line = cart.add_item(soup, 3)

      expect(line).to be_persisted
      expect(cart.lines.map { |cart_line| [ cart_line.item, cart_line.quantity ] }).to eq([ [ soup, 3 ] ])
    end

    it "adds to the quantity when the item is already in the cart" do
      cart.add_item(soup, 2)
      cart.add_item(soup, 3)

      expect(cart.cart_items.sole.quantity).to eq(5)
    end

    it "caps the quantity at the maximum per line" do
      cart.add_item(soup, CartItem::MAX_QUANTITY - 1)
      cart.add_item(soup, 5)

      expect(cart.cart_items.sole.quantity).to eq(CartItem::MAX_QUANTITY)
    end

    it "rejects a bad quantity without changing an existing line" do
      cart.add_item(soup, 2)

      [ 0, -1, "abc", "1.5" ].each do |bad_quantity|
        expect(cart.add_item(soup, bad_quantity).errors).not_to be_empty
      end
      expect(cart.cart_items.sole.reload.quantity).to eq(2)
    end

    it "rejects a quantity above the maximum for a new line" do
      line = cart.add_item(soup, CartItem::MAX_QUANTITY + 1)

      expect(line.errors[:quantity]).to include("must be less than or equal to #{CartItem::MAX_QUANTITY}")
    end

    it "rejects items that cannot be ordered, with a clear reason" do
      sold_out = create(:item, :unavailable, category:)
      retired = create(:item, :retired, category:)
      hidden = create(:item, category: create(:category, active: false))

      expect(cart.add_item(sold_out).errors.full_messages).to eq([ "This item is sold out." ])
      expect(cart.add_item(retired).errors.full_messages).to eq([ "This item is no longer on the menu." ])
      expect(cart.add_item(hidden).errors.full_messages).to eq([ "This item is no longer on the menu." ])
      expect(cart.cart_items.count).to eq(0)
    end

    it "limits how many different items a cart can hold" do
      stub_const("Cart::MAX_LINES", 1)
      cart.add_item(soup)

      line = cart.add_item(burger)

      expect(line.errors.full_messages).to eq([ "Your cart is full. Remove an item before adding a new one." ])
      expect(cart.cart_items.count).to eq(1)
    end

    it "saves a new cart together with its first line" do
      new_cart = described_class.new(token: "new-guest-token")

      expect { new_cart.add_item(soup) }.to change(described_class, :count).by(1).and change(CartItem, :count).by(1)
      expect(new_cart).to be_persisted
    end

    it "does not save a new cart when the first line is invalid" do
      new_cart = described_class.new(token: "new-guest-token")

      expect { new_cart.add_item(create(:item, :unavailable)) }.not_to change(described_class, :count)
    end
  end

  describe "#update_quantity" do
    before { cart.add_item(soup, 2) }

    it "changes the quantity of a line" do
      expect(cart.update_quantity(soup, 7).errors).to be_empty
      expect(cart.cart_items.sole.reload.quantity).to eq(7)
    end

    it "does not allow zero or more than the maximum" do
      expect(cart.update_quantity(soup, 0).errors[:quantity]).to be_present
      expect(cart.update_quantity(soup, CartItem::MAX_QUANTITY + 1).errors[:quantity]).to be_present
      expect(cart.cart_items.sole.reload.quantity).to eq(2)
    end

    it "does not change a line whose item is sold out" do
      soup.update!(status: :unavailable)

      expect(cart.update_quantity(soup, 3).errors.full_messages).to eq([ "This item is sold out." ])
    end
  end

  describe "#remove_item" do
    it "deletes the line" do
      cart.add_item(soup)

      expect { cart.remove_item(soup) }.to change(CartItem, :count).by(-1)
      expect(cart).to be_empty
    end
  end

  describe "totals and problem lines" do
    before do
      cart.add_item(soup, 2)
      cart.add_item(burger, 1)
    end

    it "sums quantities and current prices" do
      expect(cart.total_quantity).to eq(3)
      expect(cart.subtotal_cents).to eq(2_250)
    end

    it "always uses the current item price" do
      soup.update!(price: "6.00")

      expect(described_class.find(cart.id).subtotal_cents).to eq(2_450)
    end

    it "splits lines that cannot be ordered and leaves them out of the subtotal" do
      soup.update!(status: :unavailable)
      fresh_cart = described_class.find(cart.id)

      expect(fresh_cart.problem_lines.map(&:item)).to eq([ soup ])
      expect(fresh_cart.purchasable_lines.map(&:item)).to eq([ burger ])
      expect(fresh_cart.subtotal_cents).to eq(1_250)
      expect(fresh_cart.total_quantity).to eq(3)
    end

    it "treats retired items and inactive categories as problem lines" do
      soup.update!(status: :retired)
      category.update!(active: false)

      expect(described_class.find(cart.id).problem_lines.map(&:item)).to contain_exactly(soup, burger)
    end
  end

  describe "#checkout_problem" do
    it "explains why an empty cart cannot be ordered" do
      expect(described_class.new(token: "unsaved").checkout_problem).to eq("Your cart is empty. Add something from the menu first.")
    end

    it "explains that a problem line blocks checkout, and is nil when the cart can be ordered" do
      cart.add_item(soup)
      expect(cart.checkout_problem).to be_nil

      soup.update!(status: :unavailable)
      expect(described_class.find(cart.id).checkout_problem).to start_with("Some items in your cart can't be ordered")
    end
  end

  it "reads its lines again from the database with reload_lines" do
    cart.add_item(soup)
    expect(cart.lines.size).to eq(1)
    create(:cart_item, cart:, item: burger)

    expect(cart.reload_lines.map(&:item)).to eq([ soup, burger ])
  end

  it "removes every line with clear! and keeps the cart" do
    cart.add_item(soup)
    cart.add_item(burger)

    cart.clear!

    expect(cart).to be_empty
    expect(described_class.exists?(cart.id)).to be(true)
  end

  describe "#clear!" do
    def queries_while
      count = 0
      counter = ->(*, payload) { count += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { yield }
      count
    end

    def cart_with_lines(number)
      create(:cart).tap do |new_cart|
        create_list(:item, number, category:).each { |item| new_cart.add_item(item) }
      end
    end

    it "deletes the lines in the database and marks the cart as changed" do
      full = cart_with_lines(3)
      changed_before = full.reload.updated_at

      travel 1.minute do
        full.clear!
      end

      expect(CartItem.where(cart: full)).to be_empty
      expect(full.reload.updated_at).to be > changed_before
    end

    it "takes 2 queries however many lines the cart has" do
      small = described_class.find(cart_with_lines(1).id)
      large = described_class.find(cart_with_lines(5).id)

      expect(queries_while { small.clear! }).to eq(2)
      expect(queries_while { large.clear! }).to eq(2)
    end

    it "leaves other carts' lines alone" do
      other = cart_with_lines(2)

      cart_with_lines(3).clear!

      expect(other.reload).not_to be_empty
      expect(CartItem.where(cart: other).count).to eq(2)
    end
  end

  it "is empty when it has no lines, including an unsaved cart" do
    expect(described_class.new(token: "unsaved")).to be_empty
    expect(described_class.new(token: "unsaved").total_quantity).to eq(0)
    expect(cart).to be_empty
  end

  describe ".purge_stale_guest_carts" do
    it "deletes guest carts not changed for 30 days, with their lines, and keeps the rest" do
      stale = create(:cart)
      create(:cart_item, cart: stale)
      stale.update_column(:updated_at, 31.days.ago)
      fresh = create(:cart)
      old_user_cart = create(:cart, :for_user)
      old_user_cart.update_column(:updated_at, 90.days.ago)

      expect(described_class.purge_stale_guest_carts).to eq(1)
      expect(described_class.all).to contain_exactly(fresh, old_user_cart)
      expect(CartItem.count).to eq(0)
    end

    it "uses one SELECT and one DELETE however many carts and lines there are" do
      3.times do
        stale = create(:cart)
        create_list(:cart_item, 2, cart: stale)
        stale.update_column(:updated_at, 31.days.ago)
      end

      queries = 0
      counter = ->(*, payload) { queries += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) }
      purged = ActiveSupport::Notifications.subscribed(counter, "sql.active_record") do
        described_class.purge_stale_guest_carts
      end

      expect(purged).to eq(3)
      expect(queries).to eq(2)
      expect(CartItem.count).to eq(0)
    end
  end

  # The cart_items foreign key has ON DELETE CASCADE: the database removes the lines, not Rails.
  it "has its lines deleted by the database when the cart row is deleted" do
    cart = create(:cart)
    create(:cart_item, cart:)

    expect { cart.delete }.to change(CartItem, :count).from(1).to(0)
  end

  it "still deletes its lines when destroyed through Rails" do
    cart = create(:cart)
    create(:cart_item, cart:)

    expect { cart.destroy! }.to change(CartItem, :count).from(1).to(0)
  end
end
