require "rails_helper"

RSpec.describe Orders::PlaceOrder do
  let(:user) { create(:user, name: "Sam Customer") }
  let(:cart) { create(:cart, :for_user, user:) }
  let(:category) { create(:category) }
  let(:soup) { create(:item, category:, name: "Tomato Soup", price: "5.00") }
  let(:burger) { create(:item, category:, name: "Beef Burger", price: "12.50") }
  let(:delivery_params) do
    { fulfillment_type: "delivery", customer_name: "Sam Customer", phone: "555 010 2030",
      address_line1: "12 Market Street", city: "Springfield", notes: "Ring twice" }
  end
  let(:pickup_params) { { fulfillment_type: "pickup", customer_name: "Sam Customer", phone: "555 010 2030" } }

  def place(params = delivery_params, for_cart: cart)
    described_class.call(user:, cart: for_cart, params:)
  end

  before do
    cart.add_item(soup, 2)
    cart.add_item(burger, 1)
  end

  it "creates a delivery order with snapshots and server totals, and empties the cart" do
    result = place

    expect(result).to be_success
    order = result.order
    expect(order).to be_persisted
    expect(order).to have_attributes(user:, status: "ordered", fulfillment_type: "delivery", notes: "Ring twice",
      subtotal_cents: 2_250, delivery_fee_cents: 300, total_cents: 2_550)
    expect(order.placed_at).to be_present
    expect(order.order_items.map { |line| [ line.item_name, line.unit_price_cents, line.quantity, line.line_total_cents ] })
      .to eq([ [ "Tomato Soup", 500, 2, 1_000 ], [ "Beef Burger", 1_250, 1, 1_250 ] ])
    expect(cart.cart_items.count).to eq(0)
  end

  it "charges no delivery fee and stores no address for pickup" do
    result = place(pickup_params.merge(address_line1: "Typed before switching"))

    expect(result.order).to have_attributes(delivery_fee_cents: 0, total_cents: 2_250, address_line1: nil)
  end

  it "uses the current menu price, not the price when the item was added" do
    soup.update!(price: "6.00")

    expect(place.order.subtotal_cents).to eq(2_450)
  end

  it "ignores totals, status and other fields that are not checkout fields" do
    result = place(delivery_params.merge(total_cents: 1, subtotal_cents: 1, status: "completed", order_number: "DD-1"))

    expect(result.order).to have_attributes(total_cents: 2_550, subtotal_cents: 2_250, status: "ordered")
    expect(result.order.order_number).not_to eq("DD-1")
  end

  it "fails with a clear message when the cart is empty" do
    empty_cart = create(:cart, :for_user)

    result = place(for_cart: empty_cart)

    expect(result).not_to be_success
    expect(result.order).to be_nil
    expect(result.errors).to eq([ "Your cart is empty. Add something from the menu first." ])
  end

  it "fails for an unsaved cart without touching the database" do
    expect { place(for_cart: Cart.new(user: create(:user))) }.not_to change(Cart, :count)
  end

  it "fails when an item became unavailable or was retired, and keeps the cart" do
    soup.update!(status: :unavailable)

    expect { @result = place }.not_to change(Order, :count)
    expect(@result.errors.first).to start_with("Some items in your cart can't be ordered right now.")
    expect(cart.cart_items.count).to eq(2)

    soup.update!(status: :retired)
    expect(place).not_to be_success
  end

  it "fails when the category was hidden" do
    category.update!(active: false)

    expect(place).not_to be_success
  end

  it "returns the unsaved order with field errors when the form is invalid" do
    result = place(delivery_params.merge(phone: "abc", city: ""))

    expect(result).not_to be_success
    expect(result.order).not_to be_persisted
    expect(result.order.errors.attribute_names).to include(:phone, :city)
    expect(result.errors).to eq(result.order.errors.full_messages)
  end

  it "rolls everything back when a step after saving the order fails" do
    allow(cart).to receive(:clear!).and_raise(ActiveRecord::RecordNotDestroyed)

    expect { place }.to raise_error(ActiveRecord::RecordNotDestroyed)
    expect(Order.count).to eq(0)
    expect(OrderItem.count).to eq(0)
    expect(cart.cart_items.count).to eq(2)
  end

  it "refuses a customer whose email is not confirmed, saves nothing and keeps the cart" do
    unconfirmed_cart = create(:cart, :for_user, user: create(:user, :unconfirmed))
    unconfirmed_cart.add_item(soup, 1)

    result = nil
    expect { result = described_class.call(user: unconfirmed_cart.user, cart: unconfirmed_cart, params: delivery_params) }
      .not_to have_enqueued_mail(OrderMailer)

    expect(result).not_to be_success
    expect(result.order).to be_nil
    expect(result.errors).to eq([ "Please confirm your email before placing an order. We sent you a link." ])
    expect(Order.count).to eq(0)
    expect(unconfirmed_cart.cart_items.count).to eq(1)
  end

  describe "confirmation email" do
    it "queues exactly one confirmation for the new order" do
      expect { place }.to have_enqueued_mail(OrderMailer, :confirmation)
        .with(have_attributes(user:, status: "ordered", total_cents: 2_550)).once
    end

    it "queues nothing when the order is not placed" do
      expect { place(delivery_params.merge(phone: "abc")) }.not_to have_enqueued_mail
      expect { place(for_cart: create(:cart, :for_user)) }.not_to have_enqueued_mail
    end

    it "queues nothing when the transaction is rolled back" do
      allow(cart).to receive(:clear!).and_raise(ActiveRecord::RecordNotDestroyed)

      expect { expect { place }.to raise_error(ActiveRecord::RecordNotDestroyed) }.not_to have_enqueued_mail
    end

    it "queues nothing when an outer transaction rolls back" do
      expect {
        ActiveRecord::Base.transaction do
          place
          raise ActiveRecord::Rollback
        end
      }.not_to have_enqueued_mail
      expect(Order.count).to eq(0)
    end

    it "queues the confirmation only once an outer transaction commits" do
      expect {
        ActiveRecord::Base.transaction do
          expect { place }.not_to have_enqueued_mail
        end
      }.to have_enqueued_mail(OrderMailer, :confirmation).once
    end

    it "still places the order when the email fails" do
      allow(OrderMailer).to receive(:confirmation).and_raise(StandardError, "mail server down")
      allow(Rails.logger).to receive(:error)

      result = place

      expect(result).to be_success
      expect(result.order).to be_persisted
      expect(cart.cart_items.count).to eq(0)
      expect(Rails.logger).to have_received(:error).with(/confirmation email for order #{result.order.id} not queued/)
    end
  end

  it "does not create a second order when called twice for the same cart" do
    first = place
    second = place

    expect(first).to be_success
    expect(second).not_to be_success
    expect(second.errors).to eq([ "Your cart is empty. Add something from the menu first." ])
    expect(Order.count).to eq(1)
  end
end
