require "rails_helper"

RSpec.describe Orders::ChangeStatus do
  let(:customer) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let(:now) { Time.zone.local(2026, 12, 10, 18, 0) }

  def change(order, to, actor)
    travel_to(now) { described_class.call(order:, to:, actor:) }
  end

  # Placed an hour before the change, so the status times stay in order (orders_status_times_in_order).
  def order_with_status(status)
    create(:order, :with_items, user: customer, status:, placed_at: now - 1.hour)
  end

  # The factory sets every status time of these orders to placed_at; a refused change writes none.
  def expect_unchanged(result, order, status)
    expect(result).not_to be_success
    expect(order.reload.status).to eq(status)
    status_times = order.attributes.values_at("preparing_at", "completed_at", "cancelled_at").compact
    expect(status_times).to all(eq(order.placed_at))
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

  describe "status email" do
    %w[ordered:preparing ordered:cancelled preparing:completed preparing:cancelled].each do |pair|
      from, to = pair.split(":")

      it "queues exactly one #{to} email when an admin moves an order from #{from}" do
        order = order_with_status(from)

        expect { change(order, to, admin) }
          .to have_enqueued_mail(OrderMailer, :status_changed).with(order, to, "restaurant").once
      end
    end

    it "queues one cancelled email that says the customer cancelled" do
      order = order_with_status(:ordered)

      expect { change(order, :cancelled, customer) }
        .to have_enqueued_mail(OrderMailer, :status_changed).with(order, "cancelled", "customer").once
    end

    it "queues nothing when the change fails" do
      expect { change(order_with_status(:completed), "cancelled", admin) }.not_to have_enqueued_mail
      expect { change(order_with_status(:preparing), :cancelled, customer) }.not_to have_enqueued_mail
      expect { change(order_with_status(:ordered), "shipped", admin) }.not_to have_enqueued_mail
      expect { change(order_with_status(:ordered), :cancelled, nil) }.not_to have_enqueued_mail
    end

    it "queues nothing when an outer transaction rolls back" do
      order = order_with_status(:ordered)

      expect {
        ActiveRecord::Base.transaction do
          change(order, :preparing, admin)
          raise ActiveRecord::Rollback
        end
      }.not_to have_enqueued_mail
      expect(order.reload.status).to eq("ordered")
    end

    it "queues the email only once an outer transaction commits" do
      order = order_with_status(:ordered)

      expect {
        ActiveRecord::Base.transaction do
          expect { change(order, :preparing, admin) }.not_to have_enqueued_mail
        end
      }.to have_enqueued_mail(OrderMailer, :status_changed).with(order, "preparing", "restaurant").once
    end

    it "still saves the change when the email fails" do
      order = order_with_status(:ordered)
      allow(OrderMailer).to receive(:status_changed).and_raise(StandardError, "mail server down")
      allow(Rails.logger).to receive(:error)

      result = change(order, :preparing, admin)

      expect(result).to be_success
      expect(order.reload.status).to eq("preparing")
      expect(Rails.logger).to have_received(:error).with(/status_changed email for order #{order.id} not queued/)
    end
  end

  it "checks the latest saved status, not a stale copy in memory" do
    order = order_with_status(:ordered)
    Order.find(order.id).update!(status: :preparing, preparing_at: 1.minute.ago)

    result = change(order, :cancelled, customer)

    expect(result).not_to be_success
    expect(order.reload.status).to eq("preparing")
  end
end
