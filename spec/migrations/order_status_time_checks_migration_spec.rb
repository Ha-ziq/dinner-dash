require "rails_helper"
require Rails.root.join("db/migrate/20261217140000_add_status_time_checks_to_orders")

# PostgreSQL runs schema changes inside the test transaction, so they are rolled back afterwards.
RSpec.describe "Status time checks on orders" do
  let(:migration) { AddStatusTimeChecksToOrders.new.tap { |m| m.verbose = false } }
  let(:check_names) do
    %w[orders_completed_at_matches_status orders_cancelled_at_matches_status
      orders_preparing_at_matches_status orders_status_times_in_order]
  end

  def order_checks
    ActiveRecord::Base.connection.check_constraints(:orders).map(&:name)
  end

  it "removes the four checks on rollback and adds them back" do
    expect(order_checks).to include(*check_names)

    migration.migrate(:down)
    expect(order_checks).not_to include(*check_names)

    migration.migrate(:up)
    expect(order_checks).to include(*check_names)
  end
end
