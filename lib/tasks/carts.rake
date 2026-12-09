namespace :carts do
  desc "Delete guest carts that have not changed for the number of days in guest_cart_expiry_days"
  task purge_stale: :environment do
    purged = Cart.purge_stale_guest_carts
    Rails.logger.info("carts:purge_stale deleted #{purged} stale guest carts")
  end
end
