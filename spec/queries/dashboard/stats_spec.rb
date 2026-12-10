require "rails_helper"

RSpec.describe Dashboard::Stats do
  # 15:00 on 10 December in the app time zone (Karachi, UTC+5).
  let(:now) { Time.zone.local(2026, 12, 10, 15, 0) }
  let(:burger) { create(:item, name: "Burger", price: "10.00") }
  let(:salad) { create(:item, name: "Salad", price: "5.00") }

  def stats(range)
    described_class.new(range:, now:)
  end

  def place_order(at:, lines:, fulfillment: :pickup, status: nil, completed_at: nil)
    order = build(:order, fulfillment, *[ status ].compact, placed_at: at)
    order.completed_at = completed_at if completed_at
    lines.each do |item, quantity|
      order.order_items.build(item:, item_name: item.name, unit_price_cents: item.price_cents, quantity:,
        line_total_cents: item.price_cents * quantity)
    end
    order.subtotal_cents = order.order_items.sum(&:line_total_cents)
    order.total_cents = order.subtotal_cents + order.delivery_fee_cents
    order.tap(&:save!)
  end

  def local(day, hour, min = 0)
    Time.zone.local(2026, 12, day, hour, min)
  end

  context "with orders across days, statuses and ranges" do
    before do
      # Placed today and still open: counts as an order, not as a sale.
      place_order(at: local(10, 9), fulfillment: :delivery, lines: { burger => 2 })
      place_order(at: local(10, 0, 1), status: :preparing, lines: { salad => 1 })
      # Placed yesterday at 23:59, completed today at 00:01: an order yesterday, a sale today.
      place_order(at: local(9, 23, 59), status: :completed, completed_at: local(10, 0, 1), lines: { burger => 1 })
      place_order(at: local(10, 10), fulfillment: :delivery, status: :cancelled, lines: { burger => 5 })
      # 4 Dec, the first day of the 7 day range.
      place_order(at: local(4, 12), status: :completed, completed_at: local(4, 13), lines: { salad => 3 })
      # Placed 2 Dec (outside 7 days), completed yesterday at 23:59: a sale on 9 Dec only.
      place_order(at: local(2, 12), status: :completed, completed_at: local(9, 23, 59), lines: { burger => 3 })
      place_order(at: local(3, 12), lines: { burger => 1 })
      place_order(at: Time.zone.local(2026, 11, 10, 12), lines: { salad => 1 })
    end

    it "counts waiting orders of any date, ignoring the range" do
      expect(stats("today").waiting_orders_count).to eq(3)
      expect(stats("30_days").waiting_orders_count).to eq(3)
    end

    it "counts orders by the day they were placed, without cancelled ones" do
      expect(stats("today").orders_count).to eq(2)
      expect(stats("7_days").orders_count).to eq(4)
      expect(stats("30_days").orders_count).to eq(6)
    end

    it "counts sales from completed orders only, on the day they were completed" do
      today = stats("today")

      expect(today.completed_orders_count).to eq(1)
      expect(today.sales_cents).to eq(1_000)
      expect(today.average_order_cents).to eq(1_000)
    end

    it "includes orders placed before the range but completed in it" do
      week = stats("7_days")

      expect(week.completed_orders_count).to eq(3)
      expect(week.sales_cents).to eq(5_500)
      expect(week.average_order_cents).to eq(1_833)
    end

    it "uses today plus the 29 days before for 30 days" do
      month = stats("30_days")

      expect(month.period.begin).to eq(Time.zone.local(2026, 11, 11))
      expect(month.sales_cents).to eq(5_500)
    end

    it "breaks down every status of orders placed in the range, cancelled included" do
      expect(stats("today").status_counts).to eq(
        "ordered" => 1, "preparing" => 1, "completed" => 0, "cancelled" => 1, "all" => 3
      )
    end

    it "splits pickup and delivery of orders placed in the range, without cancelled ones" do
      expect(stats("today").fulfillment_counts).to eq("delivery" => 1, "pickup" => 1)
      expect(stats("7_days").fulfillment_counts).to eq("delivery" => 1, "pickup" => 3)
    end

    it "ranks top items from orders completed in the range" do
      expect(stats("today").top_items.map(&:to_h)).to eq([ { name: "Burger", quantity: 1, sales_cents: 1_000 } ])
      expect(stats("7_days").top_items.map(&:to_h)).to eq([
        { name: "Burger", quantity: 4, sales_cents: 4_000 },
        { name: "Salad", quantity: 3, sales_cents: 1_500 }
      ])
    end

    it "lists one row per local day: orders placed and sales completed that day" do
      days = stats("7_days").days

      expect(days.size).to eq(7)
      expect(days.map { |day| [ day.date.day, day.orders_count, day.sales_cents ] }).to eq([
        [ 4, 1, 1_500 ], [ 5, 0, 0 ], [ 6, 0, 0 ], [ 7, 0, 0 ], [ 8, 0, 0 ], [ 9, 1, 3_000 ], [ 10, 2, 1_000 ]
      ])
      expect(stats("7_days").best_day_sales_cents).to eq(3_000)
      expect(stats("30_days").days.size).to eq(30)
    end

    it "puts placed and completed times near midnight on the right local day, not the UTC day" do
      # 00:01 local on 10 Dec is still 9 Dec in UTC; 23:59 local on 9 Dec is 18:59 UTC.
      days = stats("7_days").days.index_by(&:date)

      expect(days[Date.new(2026, 12, 10)]).to have_attributes(orders_count: 2, sales_cents: 1_000)
      expect(days[Date.new(2026, 12, 9)]).to have_attributes(orders_count: 1, sales_cents: 3_000)
    end

    it "shows the daily table only for the longer ranges" do
      expect(stats("today")).not_to be_daily
      expect(stats("7_days")).to be_daily
      expect(stats("30_days")).to be_daily
    end

    it "lists recent orders of any status and date, newest first" do
      recent = stats("today").recent_orders

      expect(recent.size).to eq(8)
      expect(recent.map(&:placed_at)).to eq(recent.map(&:placed_at).sort.reverse)
      expect(recent.map(&:status)).to include("cancelled")
    end

    it "runs one query per number and none twice" do
      week = stats("7_days")
      read_everything = lambda do
        [ week.waiting_orders_count, week.orders_count, week.completed_orders_count, week.sales_cents,
          week.average_order_cents, week.status_counts, week.fulfillment_counts, week.top_items, week.recent_orders,
          week.days, week.best_day_sales_cents ]
      end

      expect(count_queries(&read_everything)).to eq(10)
      expect(count_queries(&read_everything)).to eq(0)
    end
  end

  it "adds an order to sales on the day it is completed, not when it is placed" do
    order = place_order(at: now - 1.day, lines: { burger => 1 })

    expect(stats("7_days").sales_cents).to eq(0)

    order.update!(status: :completed, preparing_at: now, completed_at: now)

    expect(stats("today").sales_cents).to eq(1_000)
    expect(stats("today").orders_count).to eq(0)
    expect(stats("7_days").days.last(2).map(&:sales_cents)).to eq([ 0, 1_000 ])
  end

  it "keeps the 5 best sellers, breaking ties by name" do
    items = %w[Fig Date Cake Bun Apple Egg].map { |name| create(:item, name:, price: "1.00") }
    place_order(at: now, status: :completed, completed_at: now, lines: items.zip([ 1, 1, 1, 1, 1, 1 ]).to_h)
    place_order(at: now, status: :completed, completed_at: now, lines: { items.first => 2 })

    expect(stats("today").top_items.map(&:name)).to eq(%w[Fig Apple Bun Cake Date])
  end

  it "keeps only the 10 most recent orders" do
    orders = Array.new(11) { |index| place_order(at: now - index.hours, lines: { salad => 1 }) }

    expect(stats("today").recent_orders).to eq(orders.first(10))
  end

  it "rounds the average to whole cents" do
    place_order(at: now, status: :completed, completed_at: now, lines: { create(:item, price: "1.00") => 1 })
    place_order(at: now, status: :completed, completed_at: now, lines: { create(:item, price: "1.01") => 1 })

    expect(stats("today").average_order_cents).to eq(101)
  end

  it "returns zeros and empty lists when there are no orders" do
    empty = stats("30_days")

    expect([ empty.waiting_orders_count, empty.orders_count, empty.completed_orders_count, empty.sales_cents,
      empty.average_order_cents ]).to eq([ 0, 0, 0, 0, 0 ])
    expect(empty.status_counts.values).to all(eq(0))
    expect(empty.fulfillment_counts).to eq("delivery" => 0, "pickup" => 0)
    expect(empty.top_items).to be_empty
    expect(empty.recent_orders).to be_empty
    expect(empty.days.map(&:sales_cents)).to all(eq(0))
    expect(empty.best_day_sales_cents).to eq(0)
  end

  it "falls back to today for unknown or missing ranges" do
    expect(described_class.new(range: "90_days").range).to eq("today")
    expect(described_class.new(range: nil).range).to eq("today")
    expect(described_class.new(range: [ "7_days" ]).range).to eq("today")
    expect(described_class.new.range).to eq("today")
  end

  def count_queries(&block)
    queries = 0
    counter = lambda do |_name, _start, _finish, _id, payload|
      queries += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) || payload[:cached]
    end
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
    queries
  end
end
