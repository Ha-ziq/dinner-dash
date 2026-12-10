require "rails_helper"

RSpec.describe OrdersHelper, type: :helper do
  describe "#order_timeline_steps" do
    def steps_for(order)
      helper.order_timeline_steps(order).map { |step| [ step.label, step.state ] }
    end

    it "marks Ordered current and the rest upcoming for a new order" do
      order = build(:order)

      expect(steps_for(order)).to eq([ [ "Ordered", :current ], [ "Preparing", :upcoming ], [ "Completed", :upcoming ] ])
      expect(helper.order_timeline_steps(order).first.time).to eq(order.placed_at)
    end

    it "marks earlier steps done for a preparing order" do
      expect(steps_for(build(:order, :preparing)))
        .to eq([ [ "Ordered", :done ], [ "Preparing", :current ], [ "Completed", :upcoming ] ])
    end

    it "ends with Completed for a completed order" do
      expect(steps_for(build(:order, :completed)))
        .to eq([ [ "Ordered", :done ], [ "Preparing", :done ], [ "Completed", :current ] ])
    end

    it "skips Preparing when the order was cancelled straight away" do
      expect(steps_for(build(:order, :cancelled))).to eq([ [ "Ordered", :done ], [ "Cancelled", :current ] ])
    end

    it "keeps Preparing when the order was cancelled while being prepared" do
      order = build(:order, :cancelled, preparing_at: 1.hour.ago)

      expect(steps_for(order)).to eq([ [ "Ordered", :done ], [ "Preparing", :done ], [ "Cancelled", :current ] ])
    end
  end

  describe "#cancel_blocked_reason" do
    it "explains preparing and completed orders and says nothing otherwise" do
      expect(helper.cancel_blocked_reason(build(:order, :preparing))).to include("already being prepared")
      expect(helper.cancel_blocked_reason(build(:order, :completed))).to include("completed")
      expect(helper.cancel_blocked_reason(build(:order))).to be_nil
      expect(helper.cancel_blocked_reason(build(:order, :cancelled))).to be_nil
    end
  end

  describe "#order_address" do
    it "puts the address on separate lines and escapes it" do
      order = build(:order, address_line1: "1 <b>Main</b> St", address_line2: nil, city: "Lahore", postal_code: "54000")

      expect(helper.order_address(order)).to eq("1 &lt;b&gt;Main&lt;/b&gt; St<br>Lahore 54000")
    end
  end
end
