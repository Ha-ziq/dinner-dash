require "rails_helper"

RSpec.describe OrderMailer do
  let(:user) { create(:user, email: "sam@example.test") }
  let(:soup) { create(:item, name: "Tomato Soup", price: "5.00") }
  let(:burger) { create(:item, name: "Beef Burger", price: "12.50") }

  # 2 x Tomato Soup ($10.00) and 1 x Beef Burger ($12.50).
  def order_for(fulfillment_type)
    order = build(:order, fulfillment_type, user:, customer_name: "Sam Customer")
    order.order_items = [
      build(:order_item, order:, item: soup, quantity: 2),
      build(:order_item, order:, item: burger, quantity: 1)
    ]
    order.subtotal_cents = 2_250
    order.total_cents = order.subtotal_cents + order.delivery_fee_cents
    order.save!
    order
  end

  def bodies(mail)
    [ mail.html_part.body.decoded, mail.text_part.body.decoded ]
  end

  shared_examples "an order email" do
    it "goes to the customer from the restaurant address, with an HTML and a text part" do
      expect(mail.to).to eq([ "sam@example.test" ])
      expect(mail.from).to eq([ Rails.configuration.x.dinner_dash.mailer_from ])
      expect(mail).to be_multipart
      expect(mail.html_part.content_type).to start_with("text/html")
      expect(mail.text_part.content_type).to start_with("text/plain")
    end

    it "lists the order number, items, totals and a link to the order in both parts" do
      bodies(mail).each do |body|
        expect(body).to include("Dinner Dash", order.order_number, "Tomato Soup", "Beef Burger",
          "$10.00", "$12.50", "$22.50", "$3.00", "$25.50", "http://example.com/orders/#{order.id}",
          "12 Market Street")
      end
    end
  end

  describe "#confirmation" do
    let(:order) { order_for(:delivery) }
    let(:mail) { described_class.confirmation(order) }

    it_behaves_like "an order email"

    it "has the placed subject" do
      expect(mail.subject).to eq("Your order #{order.order_number} is placed")
    end

    it "shows a pickup note and a free fee instead of an address for pickup" do
      pickup = described_class.confirmation(order_for(:pickup))

      bodies(pickup).each do |body|
        expect(body).to include("Pickup", "Collect your order from Dinner Dash.", "Free", "$22.50")
        expect(body).not_to include("Delivery to")
      end
    end
  end

  describe "#status_changed" do
    let(:order) { order_for(:delivery) }
    let(:mail) { described_class.status_changed(order, "preparing", "restaurant") }

    it_behaves_like "an order email"

    {
      "preparing" => "being prepared", "completed" => "completed", "cancelled" => "cancelled"
    }.each do |status, text|
      it "uses \"#{text}\" in the subject and heading for #{status}" do
        status_mail = described_class.status_changed(order, status, "restaurant")

        expect(status_mail.subject).to eq("Order #{order.order_number}: #{text}")
        bodies(status_mail).each { |body| expect(body).to include("Your order is #{text}") }
      end
    end

    it "says the customer cancelled the order" do
      bodies(described_class.status_changed(order, "cancelled", "customer")).each do |body|
        expect(body).to include("You cancelled this order.")
      end
    end

    it "says the restaurant cancelled the order" do
      bodies(described_class.status_changed(order, "cancelled", "restaurant")).each do |body|
        expect(body).to include("The restaurant cancelled this order.")
      end
    end

    it "refuses a status that has no email" do
      expect { described_class.status_changed(order, "ordered", "restaurant").subject }.to raise_error(KeyError)
    end
  end
end
