# 08: Customer orders

Status: done | Date: 2026-12-10 | Branch: set by developer
Requirement: [08-customer-orders.md](../requirements/08-customer-orders.md)

## 1. What was done
A logged in customer opens "My orders" from the account menu and sees their orders, newest first, 10 per page. The order page now has a status timeline (Ordered, Preparing, then Completed or Cancelled, with times). While an order is "ordered" the customer can cancel it. The status rules live in one table in `Order` and one service, `Orders::ChangeStatus`, which feature 09 (admin) will reuse.

## 2. How it works
1. The "Cancel order" button sends `PATCH /orders/:id/cancel`. `routes.rb` (`member { patch :cancel }`) sends it to `OrdersController#cancel`.
2. `authenticate_user!` sends guests to log in. `set_order` loads `current_user.orders.find(params[:id])`, so another user's order is a 404.
3. `authorize @order` asks `OrderPolicy#cancel?` (owner and status ordered, or admin and the move is allowed). A "no" raises `Pundit::NotAuthorizedError` and redirects back with "You are not allowed to do that." `after_action :verify_authorized` fails loudly if an action forgets to authorize.
4. The controller calls `Orders::ChangeStatus.call(order:, to: :cancelled, actor: current_user)`.
5. The service runs `order.with_lock` (reload + `SELECT ... FOR UPDATE` in a transaction). It checks the status name, `Order#can_transition_to?` (the `STATUS_TRANSITIONS` table), and the actor rule. If all pass, it saves the status and the matching timestamp from `STATUS_TIMESTAMPS` (`cancelled_at`).
6. Success: 303 redirect to the order page with "Your order is cancelled." Failure: redirect with the service's error. Nothing is written.
7. `orders/show` renders `orders/_timeline`. `OrdersHelper#order_timeline_steps` builds the steps; `policy(order).cancel?` decides between the button and `cancel_blocked_reason`.
8. `GET /orders` (`index`) authorizes `Order`, then paginates `current_user.orders.recent.includes(:order_items)` with Pagy. `includes` preloads the lines so `Order#item_count` adds quantities without one query per row.

## 3. Files and database
- Created: `app/services/orders/change_status.rb` (the only place a status changes), `app/policies/order_policy.rb` (`index?`, `show?`, `cancel?`, `Scope`), `app/helpers/orders_helper.rb` (timeline steps, "can't cancel" reason).
- Created: `app/views/orders/index.html.erb` (history and empty state), `_row.html.erb` (one order row), `_timeline.html.erb` (steps plus cancel button or reason).
- Changed: `app/models/order.rb` (`STATUS_TRANSITIONS`, `STATUS_TIMESTAMPS`, `next_statuses`, `can_transition_to?`, `item_count`), `config/routes.rb` (index and cancel).
- Changed (feature 07): `orders_controller.rb` (index, cancel, Pundit checks), `orders/show.html.erb` (timeline in the right column, back link now "My orders" instead of "Back to menu").
- Changed (layout): `shared/_header.html.erb` ("My orders" link in the account menu), `README.md` (feature list).
- Database: None. `preparing_at`, `completed_at`, `cancelled_at` already existed from 07.
- Gems added: None.

## 4. Rules and edge cases
- Transitions: ordered -> preparing or cancelled; preparing -> completed or cancelled; completed and cancelled are final. Anything else fails with a clear error and changes nothing.
- A customer can only cancel their own order, and only while it is "ordered". The policy hides the button and blocks the request; the service checks again.
- Preparing order: no button, the page says "This order is already being prepared. Please contact the restaurant to cancel." Completed: says it can no longer be cancelled. Cancelled: the timeline shows it.
- Race: an admin moves the order to preparing while the customer clicks cancel. The lock makes them run in turn and the service reads the saved status, so the cancel fails.
- Another user's order (show or cancel): 404. Guests: sent to log in.
- Timeline: a cancelled order skips "Preparing" if it never got there. The current step has `aria-current="step"` and the word "Now"; upcoming steps say "Not yet", so color is never the only signal.

## 5. Decisions and assumptions
- Customer pages load orders through `current_user.orders`, not `policy_scope`. Rule 7 of the instructions requires it. So an admin's "My orders" shows only their own orders and another user's order is a 404 for admins here too. `OrderPolicy::Scope` (admins see all) is built and tested for the admin screens in 09.
- "Number of items" on the history row is the total quantity (2 soups + 1 burger = 3 items), the same as the cart badge.
- The service locks the order row with `with_lock`, the same idea as the cart lock in 07.
- Timeline times use the `:long` format, like "Placed ..." on the same page.

## 6. Tests
Added `spec/services/orders/change_status_spec.rb`, `spec/policies/order_policy_spec.rb`, `spec/helpers/orders_helper_spec.rb`, `spec/system/customer_orders_spec.rb`. Extended `spec/models/order_spec.rb` (all 16 status pairs, `next_statuses`, `item_count`) and `spec/requests/orders_spec.rb` (index scoping, pagination, empty state, cancel allowed and denied, 404, guests).
Run: `bundle exec rspec`. Result: `335 examples, 0 failures` (Bullet quiet). RuboCop: 117 files, no offenses. Brakeman: 0 warnings.

## 7. Try it
1. Start `bin/dev`, log in as `customer@dinnerdash.test` and place an order.
2. Open the account menu, click "My orders". The order shows with its item count, total and an "Ordered" badge.
3. Open it. The timeline shows Ordered as "Now". Click "Cancel order" and confirm. The toast says "Your order is cancelled." and the timeline ends at Cancelled.
4. In `ruby bin/rails console`, set another order to preparing (`Order.last.update!(status: :preparing, preparing_at: Time.current)`). Its page shows the "already being prepared" line and no button.

## 8. Say it to my lead
Order statuses follow one table in the Order model, and every change goes through one service, `Orders::ChangeStatus`. The service locks the order row, checks the table and who is asking, then saves the status with its timestamp. Customers can only cancel their own order while it is "ordered"; Pundit's `OrderPolicy` hides the button and blocks the request, and the service checks again. Customers only ever load orders through `current_user.orders`, so other people's orders are a 404.

## Later changes
2026-12-10: The browser's `confirm()` alert was replaced app-wide by a styled `<dialog>` (`shared/_confirm_dialog`, rendered in both layouts). `confirm_dialog_controller.js` sets `Turbo.config.forms.confirm`, so every `data-turbo-confirm` opens it. `data-confirm-button` names the confirm button ("Cancel order"); focus starts on "Go back"; Escape or a backdrop click cancels.
2026-12-10: Feature 09 moved the timeline list into `orders/_status_steps` (shared with the admin order page) and the address lines into `OrdersHelper#order_address`. The pages look the same.
2026-12-11: A page number past the last page said "You have no orders yet."; it now redirects to the last page (shared fix, see 05). Spec in `spec/requests/orders_spec.rb`.
2026-12-17: Cancelling is no longer the custom `patch :cancel` member route, at the lead's request (RESTful routes only). It is `resource :cancellation, only: :create, module: :orders`: `POST /orders/:order_id/cancellation`, handled by the new `Orders::CancellationsController#create` (`app/controllers/orders/cancellations_controller.rb`). It keeps `authenticate_user!`, loads through `current_user.orders` (another user's order is a 404), `authorize @order, :cancel?` and `verify_authorized`, and calls `Orders::ChangeStatus` as before. `cancel` left `OrdersController`; `orders/_timeline` uses `order_cancellation_path(order)` with `method: :post`. Specs moved to `spec/requests/orders/cancellations_spec.rb`.
