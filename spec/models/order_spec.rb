require "rails_helper"

RSpec.describe Order do
  subject(:order) { build(:order, :with_items) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to have_many(:order_items).dependent(:destroy) }
  it { is_expected.to define_enum_for(:status).with_values(ordered: 0, preparing: 1, completed: 2, cancelled: 3) }
  it { is_expected.to define_enum_for(:fulfillment_type).with_values(delivery: 0, pickup: 1) }
  it { is_expected.to validate_presence_of(:customer_name) }
  it { is_expected.to validate_length_of(:customer_name).is_at_least(2).is_at_most(60) }
  it { is_expected.to validate_presence_of(:phone) }
  it { is_expected.to validate_length_of(:notes).is_at_most(300) }

  it "is valid from the factory and starts as ordered" do
    expect(order).to be_valid
    expect(order.status).to eq("ordered")
  end

  it "reports a blank name once, not also as too short" do
    order.customer_name = ""

    order.valid?
    expect(order.errors[:customer_name]).to eq([ "can't be blank" ])
  end

  it "reports unknown statuses and fulfillment types as validation errors" do
    expect(order).not_to allow_value("shipped").for(:status)
    expect(order).not_to allow_value("drone").for(:fulfillment_type)
  end

  it "accepts phone numbers with digits, spaces, plus, dashes and brackets only" do
    expect(order).to allow_value("+1 (555) 010-2030", "5550102").for(:phone)
    expect(order).not_to allow_value("555", "call me maybe", "1" * 21).for(:phone)
  end

  describe "address rules" do
    it "requires address line 1 and city for delivery" do
      order.assign_attributes(address_line1: " ", city: nil)

      expect(order).not_to be_valid
      expect(order.errors.attribute_names).to include(:address_line1, :city)
    end

    it "does not need an address for pickup and clears one that was typed" do
      order = build(:order, :with_items, :pickup, address_line1: "12 Market Street", city: "Springfield")

      expect(order).to be_valid
      expect(order.address_line1).to be_nil
      expect(order.city).to be_nil
    end
  end

  describe "totals" do
    it "must equal the subtotal plus the delivery fee" do
      order.total_cents = order.subtotal_cents

      expect(order).not_to be_valid
      expect(order.errors[:total_cents]).to include("must equal the subtotal plus the delivery fee")
    end

    it "rejects negative amounts" do
      order.delivery_fee_cents = -1

      expect(order).not_to be_valid
    end

    it "is checked by the database too" do
      saved = create(:order, :with_items)

      expect { saved.update_column(:total_cents, 1) }.to raise_error(ActiveRecord::StatementInvalid, /orders_total_consistent/)
    end
  end

  it "names the address fields like the checkout labels in error messages" do
    order = build(:order, address_line1: nil)
    order.valid?

    expect(order.errors.full_messages).to include("Address line 1 can't be blank")
  end

  it "needs a delivery address in the database too, but not for pickup" do
    pickup = create(:order, :with_items, :pickup)
    delivery = create(:order, :with_items)

    expect(pickup.reload).to have_attributes(address_line1: nil, city: nil)
    expect { delivery.update_column(:city, nil) }
      .to raise_error(ActiveRecord::StatementInvalid, /orders_delivery_address_present/)
  end

  it "needs at least one order item" do
    order = build(:order)

    expect(order).not_to be_valid
    expect(order.errors[:base]).to include("An order needs at least one item.")
  end

  it "strips text fields and turns blank optional fields into nil" do
    order.assign_attributes(customer_name: "  Sam  ", address_line2: "  ", notes: "Ring twice\r\nThanks  ")

    expect(order.customer_name).to eq("Sam")
    expect(order.address_line2).to be_nil
    expect(order.notes).to eq("Ring twice\nThanks")
  end

  describe "order number" do
    it "is generated on create in the DD-YYMMDD-XXXXX format" do
      travel_to Time.zone.local(2026, 12, 9, 12) do
        order = create(:order, :with_items)

        expect(order.order_number).to match(/\ADD-261209-[A-Z0-9]{5}\z/)
      end
    end

    it "uses the restaurant's local date, not the UTC date" do
      travel_to Time.utc(2026, 12, 9, 19, 30) do
        expect(create(:order, :with_items).order_number).to start_with("DD-261210-")
      end
    end

    it "never changes after it is set" do
      order = create(:order, :with_items)

      expect { order.update!(customer_name: "Sam Customer") }.not_to change(order, :order_number)
    end

    it "tries again when the random part is already taken" do
      travel_to Time.zone.local(2026, 12, 9, 12) do
        create(:order, :with_items, order_number: "DD-261209-AAAAA")
        allow(SecureRandom).to receive(:alphanumeric).and_return("AAAAA", "BBBBB")

        expect(create(:order, :with_items).order_number).to eq("DD-261209-BBBBB")
      end
    end

    it "is unique in the database" do
      create(:order, :with_items, order_number: "DD-261209-AAAAA")
      duplicate = create(:order, :with_items)

      expect { duplicate.update_column(:order_number, "DD-261209-AAAAA") }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "scopes" do
    it "lists the newest orders first" do
      older = create(:order, :with_items, placed_at: 2.days.ago)
      newer = create(:order, :with_items, placed_at: 1.hour.ago)

      expect(described_class.recent).to eq([ newer, older ])
    end

    it "filters by status and ignores unknown statuses" do
      ordered = create(:order, :with_items)
      preparing = create(:order, :with_items, :preparing)

      expect(described_class.with_status("preparing")).to eq([ preparing ])
      expect(described_class.with_status("unknown")).to contain_exactly(ordered, preparing)
    end

    it "finds orders placed inside a time period, both ends included" do
      period = Time.zone.local(2026, 12, 9)..Time.zone.local(2026, 12, 9).end_of_day
      first = create(:order, :with_items, placed_at: period.begin)
      last = create(:order, :with_items, placed_at: period.end)
      create(:order, :with_items, placed_at: period.begin - 1.second)
      create(:order, :with_items, placed_at: period.end + 1.second)

      expect(described_class.placed_between(period)).to contain_exactly(first, last)
    end

    it "finds orders completed inside a time period, both ends included" do
      period = Time.zone.local(2026, 12, 9)..Time.zone.local(2026, 12, 9).end_of_day
      # Placed the day before, so completion comes after placing (orders_status_times_in_order).
      completed_order_at = lambda do |time|
        create(:order, :with_items, :completed, placed_at: period.begin - 1.day, completed_at: time)
      end
      first = completed_order_at.call(period.begin)
      last = completed_order_at.call(period.end)
      completed_order_at.call(period.end + 1.second)
      create(:order, :with_items)

      expect(described_class.completed_between(period)).to contain_exactly(first, last)
    end

    describe ".search" do
      let!(:robin) do
        create(:order, :with_items, customer_name: "Robin Buyer", user: create(:user, email: "robin@example.test"))
      end
      let!(:kim) { create(:order, :with_items, customer_name: "Kim_Lee 100%", user: create(:user, email: "kim@example.test")) }

      it "matches order number, customer name or email, ignoring case" do
        expect(described_class.search(robin.order_number.downcase)).to eq([ robin ])
        expect(described_class.search("robin b")).to eq([ robin ])
        expect(described_class.search("KIM@EXAMPLE")).to eq([ kim ])
      end

      it "treats % and _ as plain characters" do
        expect(described_class.search("100%")).to eq([ kim ])
        expect(described_class.search("m_L")).to eq([ kim ])
        expect(described_class.search("n_B")).to be_empty
      end

      it "returns every order for a blank term" do
        expect(described_class.search(" ")).to contain_exactly(robin, kim)
        expect(described_class.search(nil)).to contain_exactly(robin, kim)
      end
    end

    it "counts orders per status plus all, with 0 for empty statuses" do
      create_list(:order, 2, :with_items)
      create(:order, :with_items, :cancelled)

      expect(described_class.count_by_status)
        .to eq("ordered" => 2, "preparing" => 0, "completed" => 0, "cancelled" => 1, "all" => 3)
      expect(described_class.where(status: :cancelled).count_by_status["all"]).to eq(1)
    end

    it "sums item quantities per order" do
      first = create(:order, :with_items, items_count: 3)
      second = create(:order, :with_items, items_count: 1)
      line = second.order_items.first
      line.update_columns(quantity: 4, line_total_cents: line.unit_price_cents * 4)

      expect(described_class.item_counts_for([ first, second ])).to eq(first.id => 3, second.id => 4)
    end
  end

  describe "status transitions" do
    allowed = {
      "ordered" => %w[preparing cancelled],
      "preparing" => %w[completed cancelled],
      "completed" => [],
      "cancelled" => []
    }

    allowed.each_key do |from|
      described_class.statuses.each_key do |to|
        expected = allowed[from].include?(to)

        it "#{expected ? 'allows' : 'denies'} #{from} -> #{to}" do
          order = build(:order, status: from)

          expect(order.can_transition_to?(to)).to be(expected)
          expect(order.can_transition_to?(to.to_sym)).to be(expected)
        end
      end

      it "lists the next statuses of #{from}" do
        expect(build(:order, status: from).next_statuses).to eq(allowed[from])
      end
    end

    it "denies an unknown status" do
      expect(build(:order).can_transition_to?("shipped")).to be(false)
    end
  end

  describe "status times" do
    let(:placed) { Time.zone.local(2026, 12, 10, 12, 0) }

    # Built and validated, so the errors can be read straight away.
    def order_with(status, **times)
      build(:order, :with_items, status:, placed_at: placed, preparing_at: nil, completed_at: nil, cancelled_at: nil, **times)
        .tap(&:validate)
    end

    it "accepts every real path through the statuses" do
      expect(order_with(:ordered)).to be_valid
      expect(order_with(:preparing, preparing_at: placed + 5.minutes)).to be_valid
      expect(order_with(:completed, preparing_at: placed + 5.minutes, completed_at: placed + 30.minutes)).to be_valid
      expect(order_with(:cancelled, cancelled_at: placed + 3.minutes)).to be_valid
      expect(order_with(:cancelled, preparing_at: placed + 5.minutes, cancelled_at: placed + 9.minutes)).to be_valid
    end

    it "needs completed_at exactly when the order is completed" do
      missing = order_with(:completed, preparing_at: placed)
      extra = order_with(:preparing, preparing_at: placed, completed_at: placed)

      expect(missing).not_to be_valid
      expect(missing.errors[:completed_at]).to include("must be set for a completed order")
      expect(extra).not_to be_valid
      expect(extra.errors[:completed_at]).to include("must be empty unless the order is completed")
    end

    it "needs cancelled_at exactly when the order is cancelled, so never next to completed_at" do
      expect(order_with(:cancelled).errors[:cancelled_at]).to include("must be set for a cancelled order")
      both = order_with(:completed, preparing_at: placed, completed_at: placed, cancelled_at: placed)
      expect(both.errors[:cancelled_at]).to include("must be empty unless the order is cancelled")
    end

    it "needs preparing_at once the kitchen started, and none before" do
      expect(order_with(:ordered, preparing_at: placed).errors[:preparing_at])
        .to include("must be empty until the order is being prepared")
      expect(order_with(:preparing).errors[:preparing_at]).to include("must be set once the order is being prepared")
      expect(order_with(:completed, completed_at: placed).errors[:preparing_at])
        .to include("must be set once the order is being prepared")
    end

    it "refuses a time earlier than the step before it" do
      early = "cannot be earlier than the step before it"

      expect(order_with(:preparing, preparing_at: placed - 1.minute).errors[:preparing_at]).to include(early)
      expect(order_with(:completed, preparing_at: placed + 10.minutes, completed_at: placed + 5.minutes)
        .errors[:completed_at]).to include(early)
      expect(order_with(:cancelled, preparing_at: placed + 10.minutes, cancelled_at: placed + 5.minutes)
        .errors[:cancelled_at]).to include(early)
      expect(order_with(:cancelled, cancelled_at: placed - 1.minute).errors[:cancelled_at]).to include(early)
    end

    # The database refuses the same rows when Rails validations are skipped.
    describe "database checks" do
      let!(:order) { create(:order, :with_items, placed_at: placed) }

      # A failed statement aborts the surrounding transaction in PostgreSQL. A savepoint per attempt
      # rolls back only that attempt, so the next one can run.
      def expect_check(name, **columns)
        expect { Order.transaction(requires_new: true) { order.update_columns(**columns) } }
          .to raise_error(ActiveRecord::StatementInvalid, /#{name}/)
      end

      it "refuses a status without its time, or a time without its status" do
        expect_check("orders_completed_at_matches_status", status: 2, preparing_at: placed)
        expect_check("orders_completed_at_matches_status", completed_at: placed)
        expect_check("orders_cancelled_at_matches_status", status: 3)
        expect_check("orders_preparing_at_matches_status", status: 1)
        expect_check("orders_preparing_at_matches_status", preparing_at: placed)
      end

      it "refuses times out of order" do
        expect_check("orders_status_times_in_order", status: 1, preparing_at: placed - 1.minute)
        expect_check("orders_status_times_in_order",
          status: 2, preparing_at: placed + 10.minutes, completed_at: placed + 5.minutes)
        expect_check("orders_status_times_in_order", status: 3, cancelled_at: placed - 1.minute)
      end

      it "accepts a consistent row" do
        expect { order.update_columns(status: 3, preparing_at: placed, cancelled_at: placed + 1.minute) }
          .not_to raise_error
      end
    end
  end

  describe "one line per item" do
    let(:soup) { create(:item, name: "Tomato Soup") }

    def line_for(order, item, quantity: 1)
      build(:order_item, order:, item:, quantity:)
    end

    it "is invalid when the same item is on two lines, and says so" do
      order = build(:order)
      order.order_items = [ line_for(order, soup), line_for(order, soup, quantity: 2) ]

      expect(order).not_to be_valid
      expect(order.errors[:base]).to include("An order can list each item only once.")
    end

    it "allows different items on one order and the same item on different orders" do
      first = build(:order)
      first.order_items = [ line_for(first, soup), line_for(first, create(:item, name: "Garlic Bread")) ]
      second = build(:order)
      second.order_items = [ line_for(second, soup) ]

      expect(first).to be_valid
      expect(second).to be_valid
    end
  end

  it "counts the total quantity of its lines" do
    order = build(:order)
    order.order_items = [ build(:order_item, order:, quantity: 2), build(:order_item, order:, quantity: 3) ]

    expect(order.item_count).to eq(5)
  end

  it "charges the delivery fee only for delivery" do
    expect(described_class.delivery_fee_cents_for(:delivery)).to eq(300)
    expect(described_class.delivery_fee_cents_for("pickup")).to eq(0)
  end
end
