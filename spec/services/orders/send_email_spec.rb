require "rails_helper"

RSpec.describe Orders::SendEmail do
  let(:order) { create(:order, :with_items) }

  it "queues the email and returns true" do
    expect { expect(described_class.call(:confirmation, order)).to be(true) }
      .to have_enqueued_mail(OrderMailer, :confirmation).with(order).once
  end

  it "logs and returns false when the mailer raises" do
    allow(OrderMailer).to receive(:confirmation).and_raise(StandardError, "template broken")
    allow(Rails.logger).to receive(:error)

    expect(described_class.call(:confirmation, order)).to be(false)
    expect(Rails.logger).to have_received(:error)
      .with("[Orders::SendEmail] confirmation email for order #{order.id} not queued: StandardError: template broken")
  end

  it "logs and returns false when the email cannot be queued" do
    delivery = instance_double(ActionMailer::MessageDelivery)
    allow(delivery).to receive(:deliver_later).and_raise(ActiveJob::EnqueueError, "queue down")
    allow(OrderMailer).to receive(:status_changed).and_return(delivery)
    allow(Rails.logger).to receive(:error)

    expect(described_class.call(:status_changed, order, "preparing", "restaurant")).to be(false)
    expect(Rails.logger).to have_received(:error).with(/status_changed email for order #{order.id} not queued/)
  end
end
