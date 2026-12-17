# 09: Admin order management

Status: done | Date: 2026-12-10 | Branch: set by developer
Requirement: [09-admin-order-management.md](../requirements/09-admin-order-management.md)

## 1. What was done
Admins open "Orders" in the sidebar and see every order, newest first, 20 per page. Status tabs show counts, and a search box finds orders by number, customer name or email. Each row has a quick button for the next step. The order page shows the customer, fulfillment, notes, items, totals and timeline, with one button per allowed next status. Status changes update the page with Turbo Streams, without a reload.

## 2. How it works
1. "Start preparing" sends `PATCH /admin/orders/:id/update_status` with `status=preparing`. `routes.rb` (`member { patch :update_status }`) sends it to `Admin::OrdersController#update_status`.
2. `Admin::BaseController` requires login and an admin (`AdminPolicy`). `set_order` loads `policy_scope(Order).find(params[:id])`, so a missing id is a 404.
3. `authorize @order` asks `OrderPolicy#update_status?` (admins only).
4. The controller calls `Orders::ChangeStatus` (from 08) with `actor: current_user`. It locks and reloads the order, checks `STATUS_TRANSITIONS`, then saves the status and its time. Bad or unknown values return an error and change nothing.
5. The controller sets a toast message and recounts the tabs (`count_by_status`, one `GROUP BY` query).
6. `update_status.turbo_stream.erb` replies with: a toast, the header badge, the status card, the row's status and next-step cells, and the five tab counts. Turbo Stream: small HTML pieces that each replace or update one element by id; ids missing from the current page are skipped. Success is 200, failure 422.
7. Without Turbo, the HTML reply redirects back (303) with the message in the flash.
8. `GET /admin/orders` (index): one GET form holds the search box and the status chips and loads into the `orders_results` Turbo Frame (debounced by `search_controller.js`, as on the menu). The controller chains `with_status`, `search`, `includes(:user)` and `recent`, paginates with Pagy, and gets item counts for the page in one grouped `SUM` (`Order.item_counts_for`).

## 3. Files and database
- Created: `app/controllers/admin/orders_controller.rb`, `app/helpers/admin/orders_helper.rb` (button labels, quick-action status, empty messages, list filters).
- Created: `app/views/admin/orders/` with `index`, `show`, `_row`, `_list_status`, `_quick_action`, `_status_badge`, `_status_card` and `update_status.turbo_stream.erb`.
- Created: `app/views/orders/_status_steps.html.erb`, the timeline list moved out of `orders/_timeline` so admin and customer pages share it.
- Changed: `config/routes.rb` (admin orders), `app/models/order.rb` (`search` scope, `count_by_status`, `item_counts_for`), `app/policies/order_policy.rb` (`update_status?`).
- Changed (feature 08): `orders/_timeline.html.erb` now renders `_status_steps`. `OrdersHelper#order_address` is new and used by `orders/show`, so the address markup is not copied.
- Changed (layout and UI): `layouts/admin.html.erb` ("Orders" is a real sidebar link instead of a "soon" label). In `application.css`, `.chip` is now `relative`, so its hidden radio no longer makes the page scroll sideways on mobile.
- Database: None. `orders.status`, `placed_at` and `user_id` were already indexed in 07.
- Gems added: None.

## 4. Rules and edge cases
- Guests go to the login page. Customers get "You are not allowed to do that." on every admin order URL, even for their own order. An unknown id gives a 404.
- Allowed moves: ordered to preparing or cancelled, and preparing to completed or cancelled. Anything else, a status that doesn't exist, or a blank or array value gets a red toast (or flash) and changes nothing. It never causes a 500.
- After a failed move the service has reloaded the order, so the stream shows the real saved status (for example, after another admin changed it).
- Search: case insensitive, up to 60 characters. `%` and `_` are escaped with `sanitize_sql_like`, and the term is escaped in the HTML. An unknown `status` shows all orders.
- Cancelling is only on the order page and asks "Cancel this order? The customer will be notified." in the app's dialog.
- Moving an order from a filtered tab (for example "Ordered") keeps the row until the next search or reload. The row's badge and the tab counts update at once.

## 5. Decisions and assumptions
- Tab counts cover all orders, not only the search result. The tabs live in the search form outside the frame (as on the menu), so they stay in sync with the search box.
- Item count is the total quantity, as on the customer page, from one grouped query. I used that instead of preloading every line.
- Navigation keeps filters in the query string (`?status=&q=&page=`) on order links, and "Back to orders" uses them. I didn't use the referer because it is unreliable.
- The row's email is shown under the customer name, so `includes(:user)` is used and an email match is visible.
- No email is sent yet, even though the confirm text says so. Feature 10 adds order emails.

## 6. Tests
Added `spec/requests/admin/orders_spec.rb` (roles, 404, list, tabs and counts, search including `%`, `_`, HTML and 60 characters, pagination, filters in links, Bullet, every valid and invalid move, unknown status, streams, HTML fallback), `spec/helpers/admin/orders_helper_spec.rb` and `spec/system/admin_order_management_spec.rb`. Extended `order_policy_spec` (`update_status?`), `order_spec` (`search`, `count_by_status`, `item_counts_for`) and `orders_helper_spec` (`order_address`).
Run: `bundle exec rspec`. Result: `398 examples, 0 failures` (Bullet quiet). RuboCop: 122 files, no offenses. Brakeman: 0 warnings.

## 7. Try it
1. Run `bin/dev` and log in as `admin@dinnerdash.test`. Click "Orders" in the sidebar.
2. Type part of a customer email in the search box: the list filters without a reload and the URL updates. Click the "Ordered" chip.
3. Click "Start preparing" on a row: a toast appears, the badge becomes "Preparing", the button becomes "Mark completed" and the counts change.
4. Open the order, then click "Mark completed". On another order, click "Cancel order" and confirm in the dialog.
5. Click "Back to orders": the same tab and search come back.

## 8. Say it to my lead
The admin order list is one GET form (search plus status chips) that loads into a Turbo Frame. Pagination, tab counts and item counts each use one query, so there is no N+1. Every status change goes through the same `Orders::ChangeStatus` service as the customer's cancel. It locks the order, checks the transition table and saves the time. The controller only checks that the user is an admin (`OrderPolicy#update_status?`) and replies with a Turbo Stream that redraws the badge, the buttons, the row and the counts, plus a toast. Bad input gets an error message, never a 500.
## Later changes
2026-12-10: Developer reported the orders table cut off its last column at 1280px (it scrolled sideways) and left empty space on big screens. The placed time now sits under the order number (one column fewer, table fits from 1280px), and the admin layout lets a page opt out of `max-w-6xl` with `content_for :full_width`; the orders list uses it. Below 1024px the table still scrolls inside its own box.
2026-12-10: The developer confirmed the status buttons work in the browser (list quick action, order page buttons, Turbo updates).
2026-12-10: Feature 12 fixed the cancel confirm text. It said "The customer will be notified.", but order emails (feature 10) are not built; it now says "This cannot be undone."
2026-12-11: `/admin/orders?page=99` said "No orders yet."; it now redirects to the last page with status and search kept (shared fix, see 05). Spec in `spec/requests/admin/orders_spec.rb`.
2026-12-17: Status changes are no longer the custom `patch :update_status` member route, at the lead's request (RESTful routes only). They are `resource :status, only: :update, module: :orders`: `PATCH /admin/orders/:order_id/status`, handled by the new `Admin::Orders::StatusesController#update` (`app/controllers/admin/orders/statuses_controller.rb`), with the same Turbo Stream reply, moved to `app/views/admin/orders/statuses/update.turbo_stream.erb`, and the same HTML fallback. Inside `Admin::Orders` a plain `Orders::ChangeStatus` would be looked up as `Admin::Orders::ChangeStatus`, so the controller writes `::Orders::ChangeStatus`. `update_status` left `Admin::OrdersController`; `_quick_action` and `_status_card` use `admin_order_status_path(order)`. Specs moved to `spec/requests/admin/orders/statuses_spec.rb`.
2026-12-17: The lead asked that an order's status and its times can never disagree (the dashboard counts revenue by `status = completed AND completed_at`). Migration `AddStatusTimeChecksToOrders` adds four CHECK constraints: `orders_completed_at_matches_status` and `orders_cancelled_at_matches_status` (`(status = 2) = (completed_at IS NOT NULL)`, both directions, which also rules out both times at once), `orders_preparing_at_matches_status` (none while ordered, required when preparing or completed, free when cancelled) and `orders_status_times_in_order` (each time not before the previous step). The concern `OrderStatusTimes` (`app/models/concerns`) repeats the rules as validations, so a bug gets a readable error instead of a 500. `Orders::ChangeStatus` already met every rule and did not change. The order factory now derives the times from `status`, starting at `placed_at`; specs that travelled before the placing time or completed before preparing were fixed. Specs in `spec/models/order_spec.rb` (Rails and database), `spec/migrations/order_status_time_checks_migration_spec.rb` and `spec/services/orders/change_status_spec.rb`.
