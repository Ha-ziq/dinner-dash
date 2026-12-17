require "rails_helper"

# Actions beyond the standard seven are nested resources, not custom member routes.
RSpec.describe "Nested resource routes", type: :routing do
  it "routes item retirement to its own controller" do
    expect(post: "/admin/items/5/retirement").to route_to("admin/items/retirements#create", item_id: "5")
    expect(delete: "/admin/items/5/retirement").to route_to("admin/items/retirements#destroy", item_id: "5")
  end

  it "routes an admin status change to its own controller" do
    expect(patch: "/admin/orders/7/status").to route_to("admin/orders/statuses#update", order_id: "7")
  end

  it "routes a customer cancellation to its own controller" do
    expect(post: "/orders/7/cancellation").to route_to("orders/cancellations#create", order_id: "7")
  end

  it "no longer has the old custom member routes" do
    expect(patch: "/admin/items/5/retire").not_to be_routable
    expect(patch: "/admin/items/5/restore").not_to be_routable
    expect(patch: "/admin/orders/7/update_status").not_to be_routable
    expect(patch: "/orders/7/cancel").not_to be_routable
  end
end
