require "rails_helper"

# The same filter Rails applies to request parameters before writing them to the log.
RSpec.describe "Filtered parameters" do
  let(:filter) { ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters) }

  it "hides the personal details a customer types at checkout" do
    order = { customer_name: "Ada Lovelace", phone: "+1 555 0100", address_line1: "1 Main St", address_line2: "Flat 2",
              city: "Springfield", postal_code: "12345", notes: "Gate code 1234" }

    expect(filter.filter(order: order)[:order].values).to all(eq("[FILTERED]"))
  end

  it "hides the name typed at sign up but keeps item and category names readable" do
    filtered = filter.filter(user: { name: "Ada Lovelace" }, item: { name: "Burger" }, category: { name: "Mains" })

    expect(filtered).to eq(user: { name: "[FILTERED]" }, item: { name: "Burger" }, category: { name: "Mains" })
  end

  it "keeps the fields that help debugging readable" do
    filtered = filter.filter(order: { fulfillment_type: "delivery" }, quantity: "2")

    expect(filtered).to eq(order: { fulfillment_type: "delivery" }, quantity: "2")
  end

  describe "in a real request", type: :request do
    it "keeps a customer's name and phone number out of the logged parameters" do
      logged = []
      subscriber = ActiveSupport::Notifications.subscribe("start_processing.action_controller") do |event|
        logged << event.payload[:params].inspect
      end

      sign_in create(:user)
      post checkout_path, params: { order: { customer_name: "Ada Lovelace", phone: "+1 555 0100" } }

      expect(logged.join).to include("[FILTERED]")
      expect(logged.join).not_to include("555 0100", "Ada Lovelace")
    ensure
      ActiveSupport::Notifications.unsubscribe(subscriber)
    end
  end
end
