# Deletes guest carts nobody touched for guest_cart_expiry_days. Solid Queue runs it every night
# in production (config/recurring.yml); `ruby bin/rails carts:purge_stale` runs it by hand.
class PurgeStaleCartsJob < ApplicationJob
  queue_as :default

  def perform
    purged = Cart.purge_stale_guest_carts
    Rails.logger.info("carts:purge_stale deleted #{purged} stale guest carts")
    purged
  end
end
