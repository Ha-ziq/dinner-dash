# The numbers on the admin dashboard for one range of days. Every number is one query, run only
# when it is first asked for. Days are calendar days in the app time zone (`config.time_zone`).
#
# Two kinds of numbers:
# - Orders that came in: counted on the day they were placed (orders, status, pickup vs delivery).
# - Money: only completed orders, counted on the day they were completed (sales, average, top items).
module Dashboard
  class Stats
    RANGE_DAYS = { "today" => 1, "7_days" => 7, "30_days" => 30 }.freeze
    DEFAULT_RANGE = "today"
    TOP_ITEMS_LIMIT = 5
    RECENT_ORDERS_LIMIT = 10
    # placed_at and completed_at are stored in UTC. These turn them into a local date in PostgreSQL,
    # so an order at 00:30 Karachi time counts for that day and not the day before.
    LOCAL_DAY_SQL = {
      placed_at: "(orders.placed_at AT TIME ZONE 'UTC' AT TIME ZONE ?)::date",
      completed_at: "(orders.completed_at AT TIME ZONE 'UTC' AT TIME ZONE ?)::date"
    }.freeze

    TopItem = Data.define(:name, :quantity, :sales_cents)
    Day = Data.define(:date, :orders_count, :sales_cents)

    attr_reader :range

    # Unknown or missing ranges fall back to today, so bad input never raises.
    def self.normalize_range(range)
      range.to_s.presence_in(RANGE_DAYS.keys) || DEFAULT_RANGE
    end

    def initialize(range: DEFAULT_RANGE, now: Time.current)
      @range = self.class.normalize_range(range)
      @now = now.in_time_zone
    end

    # From midnight of the first day to the end of today. "7_days" is today plus the 6 days before it.
    def period
      first_day = @now.to_date - (RANGE_DAYS.fetch(range) - 1)
      first_day.in_time_zone.beginning_of_day..@now.end_of_day
    end

    # All time, not only the range: these orders still need the kitchen.
    def waiting_orders_count
      @waiting_orders_count ||= Order.ordered.count
    end

    def orders_count
      @orders_count ||= placed_orders.count
    end

    def completed_orders_count
      @completed_orders_count ||= completed_orders.count
    end

    def sales_cents
      @sales_cents ||= completed_orders.sum(:total_cents)
    end

    # Per completed order. Rounded to whole cents with BigDecimal, never a float.
    def average_order_cents
      return 0 if completed_orders_count.zero?

      (sales_cents.to_d / completed_orders_count).round.to_i
    end

    # Every status (cancelled included) plus "all", for orders placed in the range.
    def status_counts
      @status_counts ||= Order.placed_between(period).count_by_status
    end

    def fulfillment_counts
      @fulfillment_counts ||= begin
        counts = placed_orders.group(:fulfillment_type).count
        Order.fulfillment_types.keys.index_with { |type| counts.fetch(type, 0) }
      end
    end

    def top_items
      @top_items ||= OrderItem.joins(:order, :item).merge(completed_orders)
        .group("items.id", "items.name")
        .order(Arel.sql("SUM(order_items.quantity) DESC"), "items.name")
        .limit(TOP_ITEMS_LIMIT)
        .pluck("items.name", Arel.sql("SUM(order_items.quantity)"), Arel.sql("SUM(order_items.line_total_cents)"))
        .map { |name, quantity, sales| TopItem.new(name:, quantity:, sales_cents: sales) }
    end

    # Any status and any date: the latest orders the admin may want to open.
    def recent_orders
      @recent_orders ||= Order.recent.limit(RECENT_ORDERS_LIMIT).to_a
    end

    def daily?
      range != "today"
    end

    # One row per day, oldest first: orders placed that day and sales completed that day. Quiet days show zeros.
    def days
      @days ||= begin
        orders_per_day = group_by_local_day(placed_orders, :placed_at).count
        sales_per_day = group_by_local_day(completed_orders, :completed_at).sum(:total_cents)
        (period.begin.to_date..period.end.to_date).map do |date|
          Day.new(date:, orders_count: orders_per_day.fetch(date, 0), sales_cents: sales_per_day.fetch(date, 0))
        end
      end
    end

    def best_day_sales_cents
      days.map(&:sales_cents).max.to_i
    end

    private

    # Orders that came in during the range, without cancelled ones.
    def placed_orders
      Order.placed_between(period).not_cancelled
    end

    # Orders finished during the range: the only ones that count as sales.
    def completed_orders
      Order.completed.completed_between(period)
    end

    def group_by_local_day(orders, column)
      orders.group(Arel.sql(Order.sanitize_sql_array([ LOCAL_DAY_SQL.fetch(column), Time.zone.tzinfo.name ])))
    end
  end
end
