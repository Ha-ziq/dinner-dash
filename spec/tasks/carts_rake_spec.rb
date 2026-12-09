require "rails_helper"
require "rake"

RSpec.describe "carts:purge_stale" do
  before(:all) { Rails.application.load_tasks unless Rake::Task.task_defined?("carts:purge_stale") }
  after { Rake::Task["carts:purge_stale"].reenable }

  it "deletes stale guest carts and keeps recent and customer carts" do
    stale = create(:cart)
    create(:cart_item, cart: stale)
    stale.update_column(:updated_at, 31.days.ago)
    recent = create(:cart)
    customer_cart = create(:cart, :for_user)
    customer_cart.update_column(:updated_at, 90.days.ago)

    Rake::Task["carts:purge_stale"].invoke

    expect(Cart.all).to contain_exactly(recent, customer_cart)
    expect(CartItem.count).to eq(0)
  end
end
