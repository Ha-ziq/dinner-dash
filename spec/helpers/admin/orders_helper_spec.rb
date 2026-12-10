require "rails_helper"

RSpec.describe Admin::OrdersHelper, type: :helper do
  describe "#quick_action_status" do
    it "offers the next step in the normal flow, never cancel" do
      expect(helper.quick_action_status(build(:order))).to eq("preparing")
      expect(helper.quick_action_status(build(:order, :preparing))).to eq("completed")
      expect(helper.quick_action_status(build(:order, :completed))).to be_nil
      expect(helper.quick_action_status(build(:order, :cancelled))).to be_nil
    end
  end

  describe "#order_status_action_label" do
    it "names the button for each target status" do
      expect(helper.order_status_action_label("preparing")).to eq("Start preparing")
      expect(helper.order_status_action_label("completed")).to eq("Mark completed")
      expect(helper.order_status_action_label("cancelled")).to eq("Cancel order")
    end
  end

  describe "#admin_orders_empty_message" do
    it "has a message per tab and a default for all orders" do
      expect(helper.admin_orders_empty_message("cancelled")).to eq("No cancelled orders.")
      expect(helper.admin_orders_empty_message(nil)).to eq("No orders yet.")
    end
  end

  describe "#order_list_filters" do
    it "keeps only the status, search and page from the query string" do
      controller.request.query_string = "status=ordered&q=kim&page=2&other=x&id="
      allow(helper).to receive(:request).and_return(controller.request)

      expect(helper.order_list_filters).to eq("status" => "ordered", "q" => "kim", "page" => "2")
    end
  end
end
