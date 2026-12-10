require "rails_helper"

RSpec.describe Orders::ChangeStatus do
  let(:customer) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let(:now) { Time.zone.local(2026, 12, 10, 18, 0) }

  def change(order, to, actor)
    travel_to(now) { described_class.call(order:, to:, actor:) }
  end

  def order_with_status(status)
    create(:order, :with_items, user: customer, status:)
  end

  def expect_unchanged(result, order, status)
    expect(result).not_to be_success
    expect(order.reload.status).to eq(status)
    expect(order.attributes.values_at("preparing_at", "completed_at", "cancelled_at").compact).to be_empty
  end

  describe "an admin" do
    {
      %w[ordered preparing] => "preparing_at",
      %w[ordered cancelled] => "cancelled_at",
      %w[preparing completed] => "completed_at",
      %w[preparing cancelled] => "cancelled_at"
    }.each do |(from, to), timestamp|
      it "moves an order from #{from} to #{to} and sets #{timestamp}" do
        order = order_with_status(from)

        result = change(order, to, admin)

        expect(result).to be_success
        expect(result.error).to be_nil
        expect(result.order.reload).to have_attributes(status: to, timestamp => now)
      end
    end

    {
      "ordered" => %w[ordered completed],
      "preparing" => %w[ordered preparing],
      "completed" => %w[ordered preparing completed cancelled],
      "cancelled" => %w[ordered preparing completed cancelled]
    }.each do |from, targets|
      targets.each do |to|
        it "cannot move an order from #{from} to #{to}" do
          order = order_with_status(from)

          result = change(order, to, admin)

          expect_unchanged(result, order, from)
          expect(result.error).to eq("An order that is #{from} cannot be changed to #{to}.")
        end
      end
    end

    it "rejects an unknown status" do
      order = order_with_status(:ordered)

      result = change(order, "shipped", admin)

      expect_unchanged(result, order, "ordered")
      expect(result.error).to eq("Unknown order status.")
    end
  end

  describe "a customer" do
    it "cancels their own ordered order and sets cancelled_at" do
      order = order_with_status(:ordered)

      result = change(order, :cancelled, customer)

      expect(result).to be_success
      expect(order.reload).to have_attributes(status: "cancelled", cancelled_at: now)
    end

    it "cannot cancel their order once it is being prepared" do
      order = order_with_status(:preparing)

      result = change(order, :cancelled, customer)

      expect(result).not_to be_success
      expect(result.error).to eq("This order can no longer be cancelled. Please contact the restaurant.")
      expect(order.reload).to have_attributes(status: "preparing", cancelled_at: nil)
    end

    it "cannot move their order to preparing" do
      order = order_with_status(:ordered)

      result = change(order, :preparing, customer)

      expect_unchanged(result, order, "ordered")
      expect(result.error).to eq("You are not allowed to change this order.")
    end

    it "cannot cancel another customer's order" do
      order = order_with_status(:ordered)

      result = change(order, :cancelled, create(:user))

      expect_unchanged(result, order, "ordered")
      expect(result.error).to eq("You are not allowed to change this order.")
    end
  end

  it "refuses a change without an actor" do
    order = order_with_status(:ordered)

    expect_unchanged(change(order, :cancelled, nil), order, "ordered")
  end

  it "checks the latest saved status, not a stale copy in memory" do
    order = order_with_status(:ordered)
    Order.find(order.id).update!(status: :preparing, preparing_at: 1.minute.ago)

    result = change(order, :cancelled, customer)

    expect(result).not_to be_success
    expect(order.reload.status).to eq("preparing")
  end
end
