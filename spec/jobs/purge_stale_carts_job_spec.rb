require "rails_helper"
# Installed with solid_queue, which loads it only when the worker starts.
require "fugit"

RSpec.describe PurgeStaleCartsJob do
  it "deletes stale guest carts, keeps recent and customer carts, and logs the count" do
    stale = create(:cart)
    create(:cart_item, cart: stale)
    stale.update_column(:updated_at, 31.days.ago)
    recent = create(:cart)
    customer_cart = create(:cart, :for_user)
    customer_cart.update_column(:updated_at, 90.days.ago)
    allow(Rails.logger).to receive(:info)

    expect(described_class.perform_now).to eq(1)
    expect(Cart.all).to contain_exactly(recent, customer_cart)
    expect(CartItem.count).to eq(0)
    expect(Rails.logger).to have_received(:info).with("carts:purge_stale deleted 1 stale guest carts")
  end

  it "is scheduled every night at 4am Karachi time in production" do
    task = YAML.load_file(Rails.root.join("config/recurring.yml")).dig("production", "purge_stale_guest_carts")
    # Solid Queue reads schedules with Fugit; parse_cronish raises on a schedule it cannot read.
    schedule = Fugit.parse_cronish(task.fetch("schedule"))

    expect(task.fetch("class").constantize).to eq(described_class)
    expect(schedule.next_time.to_t.in_time_zone("Asia/Karachi")).to have_attributes(hour: 4, min: 0)
  end
end
