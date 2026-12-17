# Ties an order's status to its time columns: completed_at only on completed orders, cancelled_at only
# on cancelled ones, preparing_at once the kitchen started, and every time after the step before it.
# The same rules are CHECK constraints on orders (migration AddStatusTimeChecksToOrders); these give a
# readable error before the database refuses the write. Kept out of Order to keep that class small.
module OrderStatusTimes
  extend ActiveSupport::Concern

  included do
    validate :status_times_match_status
    validate :status_times_in_order
  end

  private

  def status_times_match_status
    status_time_must_match(:completed_at, completed?, "completed")
    status_time_must_match(:cancelled_at, cancelled?, "cancelled")
    if ordered? && preparing_at
      errors.add(:preparing_at, "must be empty until the order is being prepared")
    elsif (preparing? || completed?) && preparing_at.nil?
      errors.add(:preparing_at, "must be set once the order is being prepared")
    end
  end

  def status_time_must_match(column, in_status, status_name)
    if in_status && self[column].nil?
      errors.add(column, "must be set for a #{status_name} order")
    elsif !in_status && self[column]
      errors.add(column, "must be empty unless the order is #{status_name}")
    end
  end

  def status_times_in_order
    status_time_not_before(:preparing_at, placed_at)
    status_time_not_before(:completed_at, preparing_at)
    status_time_not_before(:cancelled_at, preparing_at || placed_at)
  end

  def status_time_not_before(column, earlier_time)
    return if self[column].nil? || earlier_time.nil? || self[column] >= earlier_time

    errors.add(column, "cannot be earlier than the step before it")
  end
end
