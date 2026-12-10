namespace :carts do
  desc "Delete guest carts that have not changed for the number of days in guest_cart_expiry_days"
  task purge_stale: :environment do
    # Same code as the nightly scheduled job, run right now in this process.
    PurgeStaleCartsJob.perform_now
  end
end
