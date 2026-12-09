require "rails_helper"

RSpec.describe CheckoutsHelper, type: :helper do
  describe "#checkout_amounts" do
    let(:cart) { create(:cart) }

    before { cart.add_item(create(:item, price: "5.00"), 2) }

    it "adds the delivery fee for delivery" do
      expect(helper.checkout_amounts(cart, :delivery)).to eq(fee: "$3.00", total: "$13.00")
    end

    it "shows pickup as free" do
      expect(helper.checkout_amounts(cart, :pickup)).to eq(fee: "Free", total: "$10.00")
    end
  end
end
