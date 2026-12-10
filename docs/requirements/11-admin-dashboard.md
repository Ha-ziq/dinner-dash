# 11: Admin dashboard

Depends on: 09.

## Goal

A simple, useful overview for the admin: what needs attention now and how the restaurant is doing.

## Scope

In: dashboard page with a few numbers, a short recent orders list, top items, a simple daily table with CSS bars. No charts library.
Out: exports, advanced analytics, date pickers beyond three presets.

## Query object

Create `Dashboard::Stats` (in `app/queries/dashboard/stats.rb`) that takes a `range` (`today`, `7_days`, `30_days`) and returns a plain object with the numbers below. All figures use the app time zone (`Time.zone`). Document in architecture.md which time zone is configured and tell the developer that the restaurant's real time zone should be set in `config.time_zone`.

## Numbers

| Block | Definition |
|---|---|
| Waiting orders | count of orders with status `ordered` (all time, always shown first, links to the orders list filtered by `ordered`) |
| Orders in range | count of orders placed in the range (excluding cancelled) |
| Sales in range | sum of `total_cents` of non cancelled orders placed in the range. Label it "Sales" (there are no payments yet, so not "revenue") |
| Average order value | sales divided by orders, 0 when no orders |
| Status breakdown | count per status in the range |
| Pickup vs delivery | counts in the range |
| Top items | top 5 items by quantity sold in the range (from `order_items`, non cancelled orders), with quantity and sales |
| Recent orders | last 10 orders (any status) with link to each |
| Daily table | for `7_days` and `30_days`: one row per day with orders count, sales, and a CSS bar scaled to the best day |

## Page

- `/admin` shows the dashboard. Range switcher as three links or a segmented control (`?range=`), default `today`. Invalid range falls back to `today`.
- Layout: top row of 3 or 4 stat blocks (label, number, small helper text), then a two column area (top items and status breakdown), then the daily table, then recent orders. Plain and dense, no decorative charts.
- Empty ranges show zeros and a short note, never errors or divide by zero.

## Tests

- Query object: each number with seeded orders across days, statuses, and ranges. Cancelled orders excluded where stated. Time zone boundaries (an order at 23:59 and 00:01 local time). Empty data.
- Request: admin only, range param handling, invalid range.
- Efficiency: the page uses a small fixed number of queries (assert no N+1 with Bullet and keep each metric to one query).

## Acceptance criteria

- [ ] Numbers match the data and the definitions above.
- [ ] Waiting orders is the first thing the admin sees and links to the filtered list.
- [ ] Works with no data and with lots of data.
- [ ] Documentation step done: `docs/implementation/11-admin-dashboard.md`, `INDEX.md`, `architecture.md`, end-of-task report.
