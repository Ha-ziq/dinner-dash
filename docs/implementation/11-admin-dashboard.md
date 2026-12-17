# 11: Admin dashboard

Status: done | Date: 2026-12-10 | Branch: set by developer
Requirement: [11-admin-dashboard.md](../requirements/11-admin-dashboard.md). Feature 10 (order emails) was skipped for now at the developer's request; 11 depends only on 09.

## 1. What was done
`/admin` is now a real dashboard. The first block is "Waiting orders" (all `ordered` orders, any date), and it links to the orders list filtered by `ordered`. Next come orders placed, sales (completed orders) and average order for the chosen range. Below them: top 5 items, orders by status, pickup vs delivery, a day-by-day table with CSS bars (7 and 30 days only) and the 10 most recent orders. Three links switch the range: Today, Last 7 days, Last 30 days.

## 2. How it works
1. Browser sends `GET /admin?range=7_days`. `routes.rb` (`namespace :admin { root "dashboard#show" }`) sends it to `Admin::DashboardController#show`.
2. `Admin::BaseController` (from 03) requires login and `AdminPolicy#access?`, so guests go to login and customers are sent away.
3. The controller only builds `Dashboard::Stats.new(range: params[:range])`. `normalize_range` turns anything unknown (or an array) into `today`.
4. `app/queries/dashboard/stats.rb` is a query object: a plain Ruby class that holds read-only queries too big for a controller. Each number is a method that runs one query the first time it is asked for, then remembers it (`@x ||=`). That makes 10 queries for the whole page.
5. There are two kinds of number. Orders that came in (`placed_orders`: placed in the range, not cancelled) feed orders, status and pickup vs delivery. Money (`completed_orders`: status completed and `completed_at` in the range) feeds sales, average and top items.
6. `period` runs from local midnight of the first day to the end of today, in `Time.zone` (Karachi). "Last 7 days" means today plus the 6 days before.
7. The daily table uses two `GROUP BY` queries on the local date: orders by `placed_at` and sales by `completed_at`. Times are stored in UTC, so PostgreSQL turns them into a Karachi date (`AT TIME ZONE 'UTC' AT TIME ZONE 'Asia/Karachi'`). Quiet days are filled with zeros in Ruby.
8. `show.html.erb` renders the blocks and `_stat` draws one number block. `Admin::DashboardHelper` builds the range links (`aria-current="page"`), the dated description ("From Fri 4 Dec to Thu 10 Dec."), the status badges and the bar width.

## 3. Files and database
- Created: `app/queries/dashboard/stats.rb`, `app/helpers/admin/dashboard_helper.rb`, `app/views/admin/dashboard/_stat.html.erb`, `db/migrate/20261210110702_add_completed_at_index_to_orders.rb`.
- Changed: `app/controllers/admin/dashboard_controller.rb`, `app/views/admin/dashboard/show.html.erb` (replaces the "coming soon" placeholder from 03), `app/models/order.rb` (new `placed_between` and `completed_between` scopes), `README.md` (feature list), `docs/requirements/11-admin-dashboard.md` (developer changed the meaning of sales).
- Database: `AddCompletedAtIndexToOrders` adds an index on `orders.completed_at`, used by the sales queries. `placed_at`, `status` and the `order_items` keys were already indexed.
- Gems added: None. The bars are plain `div`s with a width; there is no chart library.

## 4. Rules and edge cases
- Admins only. Guests go to login. Customers are redirected with "You are not allowed to do that."
- Sales count only completed orders, on the day they were completed. An order placed yesterday and completed today is in today's sales and yesterday's orders. Open orders are not sales yet. Cancelled orders are never sales.
- Orders and pickup vs delivery leave out cancelled orders. Orders by status includes them. Waiting orders and recent orders ignore the range.
- Times at 00:01 and 23:59 Karachi time count on their own local day, even when the UTC date is different.
- No data: every number is 0, the average is 0 (no division by zero), and a note says so. Top items and recent orders show short empty messages.
- The average is rounded to whole cents with BigDecimal, never a float. An invalid `?range=` shows today, never an error.
- Top items ties are sorted by name. The item's current name is shown (grouped by item id).

## 5. Decisions and assumptions
- Sales follow completion (developer's choice): sales, average, top items and daily sales use completed orders. Orders, status and pickup vs delivery use placed orders.
- Pickup vs delivery leaves out cancelled orders, so it adds up to the orders number (developer's choice).
- Ranges are calendar days in the app time zone, not "the last 168 hours". Bars are scaled to the best sales day and are `aria-hidden`, because the numbers are already in the row.
- A query object (`app/queries`) was used, as the requirement asks. It was not built as a service, because nothing is written.

## 6. Tests
Added `spec/queries/dashboard/stats_spec.rb` (placed vs completed days, open and cancelled orders, 23:59 and 00:01 boundaries for both times, top-5 limit, rounding, empty data, bad ranges, exactly 10 queries and none repeated), `spec/helpers/admin/dashboard_helper_spec.rb` and `spec/system/admin_dashboard_spec.rb`. Rewrote `spec/requests/admin/dashboard_spec.rb`. Extended `spec/models/order_spec.rb` (both new scopes).
Run: `bundle exec rspec`. Result: `435 examples, 0 failures` (Bullet raises on N+1). RuboCop: 128 files, no offenses. Brakeman: 0 warnings.

## 7. Try it
1. Log in as `admin@dinnerdash.test` and open "Dashboard". Waiting orders comes first; click it to get the "Ordered" tab.
2. Note Sales, then complete an open order from Orders. Back on the dashboard, Today's sales go up by its total.
3. Click "Last 7 days": 7 rows appear, with orders placed and sales completed per day.
4. Try `/admin?range=nonsense`: the page shows Today.

## 8. Say it to my lead
The dashboard is a query object, `Dashboard::Stats`, that takes a range and returns every number with one query each. That's 10 queries for the whole page, whatever the amount of data. Orders count on the day they came in; sales count only completed orders, on the day they were completed. The daily table groups by the local date inside PostgreSQL, so late-night orders land on the right day. The controller is one line, and access is the same admin check every admin page uses.

## Later changes
2026-12-10: Clearer wording (real dates in the header, each hint names the range, "Times are in Karachi time" removed). The daily table fits at 768px and 360px (the bar column hides on phones).
2026-12-10: The developer completed a $165 order and sales did not go up, because sales then counted non-cancelled orders by the day they were placed. At the developer's request, sales, average, top items and daily sales now count completed orders on the day they were completed. A `completed_at` index was added, and requirement 11 was updated.

2026-12-17: The daily sales bar is an inline SVG (`<rect width="N%">`) instead of a `div` with `style="width: N%"`, because the Content Security Policy (security review fix B) blocks inline style attributes. It looks the same. Spec: `spec/requests/admin/dashboard_spec.rb`.
