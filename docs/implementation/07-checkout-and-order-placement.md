# 07: Checkout and order placement

Status: done | Date: 2026-12-09 | Branch: set by developer
Requirement: [07-checkout-and-order-placement.md](../requirements/07-checkout-and-order-placement.md)

## 1. What was done
A logged in customer can go from the cart to `/checkout/new`, choose delivery or pickup, fill in name, phone, address and notes, and place the order. The order keeps a copy of each item's name and price, totals are computed on the server, and the cart is emptied. The customer then sees a confirmation page at `/orders/:id`. Guests are sent to log in first and come back to checkout.

## 2. How it works
1. The "Checkout" link in the cart summary opens `GET /checkout/new`. `routes.rb` (`resource :checkout`) sends it to `CheckoutsController#new`.
2. `before_action :authenticate_user!` (Devise) sends guests to log in and remembers the page. `redirect_unless_cart_can_be_ordered` uses `Cart#checkout_problem` to send an empty or blocked cart back to `/cart` with an alert.
3. `checkouts/new.html.erb` shows the form and the summary. `fulfillment_toggle_controller.js` hides and disables the address fieldset for pickup and swaps the fee and total. `character_counter_controller.js` counts the notes.
4. "Place order" sends `POST /checkout`. `order_params` permits only `Order::CHECKOUT_FIELDS`, and `CheckoutsController#create` calls `Orders::PlaceOrder` (`app/services/orders/place_order.rb`).
5. Inside one transaction the service locks the cart row (`lock!` = `SELECT ... FOR UPDATE`), reads the lines again, and stops if the cart is empty or blocked. It builds the `Order` with an `OrderItem.snapshot_of` each line, sets the totals from current prices plus `Order.delivery_fee_cents_for`, saves, then calls `Cart#clear!`. Row lock: a second transaction asking for the same row waits until the first one commits.
6. `Order` validations run on save. A `before_validation` callback creates the order number and clears the address for pickup. Any error rolls everything back.
7. Success: redirect (303) to `/orders/:id` with "Your order is placed. Order DD-...". Invalid form: `render :new` with 422 and field errors. Cart changed meanwhile: redirect to the cart with the reason.
8. `OrdersController#show` loads `current_user.orders.find(params[:id])`, so anyone else's order gives a 404.

## 3. Files and database
- Created: `app/models/order.rb` (enums, validations, order number, scopes), `order_item.rb` (snapshot line), `app/services/orders/place_order.rb`, `app/controllers/checkouts_controller.rb`, `orders_controller.rb`, `app/helpers/checkouts_helper.rb` (`checkout_amounts`: formatted fee and total per choice).
- Created: `app/views/checkouts/` (`new`, `_summary`, `_field`), `app/views/orders/` (`show`, `_totals`), `app/javascript/controllers/fulfillment_toggle_controller.js`, `character_counter_controller.js`.
- Changed: `config/routes.rb` (checkout and order routes), `UiHelper` (`ORDER_STATUS_TONES`, `order_status_badge`), `spec/rails_helper.rb` (includes Rails `TimeHelpers` for `travel_to`).
- Changed (earlier features): `user.rb` (`has_many :orders, dependent: :restrict_with_error`), `cart.rb` (`checkout_problem`, `reload_lines`, `clear!`), `carts/_summary` (real "Checkout" link, disabled only while blocked), `layouts/application` and `carts/show` (mobile bar hidden with `content_for :hide_mobile_cart_bar` instead of `current_page?`, so it also stays hidden on checkout after a 422).
- Database: `CreateOrders` (FK `user_id`, unique `order_number`, indexes on `status` and `placed_at`, checks `orders_status_valid`, `orders_fulfillment_type_valid`, `orders_amounts_nonnegative`, `orders_total_consistent`). `CreateOrderItems` (FK `order_id`, FK `item_id` with `on_delete: :restrict`, checks unit price > 0, quantity > 0, line total = price x quantity).
- Gems added: None.

## 4. Rules and edge cases
- Guest on `/checkout/new`: sent to login, then back to checkout. Guest `POST /checkout`: sent to login.
- Empty cart, or a sold out, retired or hidden-category line: redirected to the cart with an alert, both on page load and again inside the locked transaction.
- Double submit: the button disables itself (`data-turbo-submits-with`). If two requests still arrive, the second waits for the lock, finds an empty cart and is redirected to the cart. Only one order is created.
- Totals, status or order number in the params are ignored: the controller permits only checkout fields and the service picks only those again.
- The price at checkout is the current menu price. Later menu changes never change the order (snapshots).
- Pickup: no fee, any typed address is cleared. Delivery: address line 1 and city required. Notes: max 300; `\r\n` is saved as `\n` so the browser counter and the server agree.
- A user with orders cannot be destroyed. An item in an order cannot be deleted in the database.

## 5. Decisions and assumptions
- Delivery is selected by default on the form. The requirement does not say which one.
- Admins can also check out, because they can use the storefront. The requirement only says "logged in customer".
- No `OrderPolicy` yet: requirement 08 adds it. Scoping through `current_user.orders` is the access check for now.
- The order number is made in a `before_validation` callback (allowed for data like slugs), retried while it exists, and backed by a unique index. Extra length limits (address 100, postal code 20) stop the form from storing huge strings.
- The summary uses `<details open>`: collapsible on mobile, toggle hidden on large screens. The notes counter is its own small Stimulus controller (one behavior each).

## 6. Tests
Added `spec/models/order_spec.rb`, `order_item_spec.rb`, `spec/services/orders/place_order_spec.rb`, `spec/requests/checkouts_spec.rb`, `orders_spec.rb`, `spec/system/checkout_spec.rb`, `spec/helpers/checkouts_helper_spec.rb`, factories `orders` (traits `:with_items`, `:delivery`, `:pickup`, `:preparing`, `:completed`, `:cancelled`) and `order_items`. Extended `cart_spec`, `user_spec`, `ui_helper_spec`, `carts_spec`.
Run: `bundle exec rspec`. Result: `257 examples, 0 failures` (agent run, Bullet quiet). RuboCop: 110 files, no offenses. Brakeman: 0 warnings.

## 7. Try it
1. Migrations are already run. Start `bin/dev`, log in as `customer@dinnerdash.test` and add two items.
2. Open the cart, click "Checkout". Switch between Delivery and Pickup: the address hides and the total changes by $3.00. Type in Notes and watch the counter.
3. Submit with an empty phone to see the error, fix it, then click "Place order". You land on the order page with the toast and the cart badge shows 0.
4. Log out and open `/checkout/new`: you go to login and come back. At 360px the summary sits above the form and collapses.

## 8. Say it to my lead
Checkout is a form that calls one service, `Orders::PlaceOrder`. Everything runs in one transaction. The service locks the cart row, checks every line again, copies the name and price into each order item, and computes the totals on the server. Then it empties the cart. If anything fails nothing is saved, and the lock means a double click cannot create two orders. Customers can only open their own orders because every lookup goes through `current_user.orders`.

## Later changes
2026-12-09: The phone hint now sits under the field (`hint_below` in `checkouts/_field`), so Name and Phone line up. The developer confirmed the rest of the UI works.
2026-12-09: Order times showed UTC (12:41 instead of 17:41). `config/application.rb` now sets `config.time_zone = "Karachi"`. The database still stores UTC; Rails converts for display ("Placed ...") and for the date in the order number, so an order at 00:30 local gets that day's date. Specs added in `spec/requests/orders_spec.rb` and `spec/models/order_spec.rb`. The server must be restarted to pick up the change.
2026-12-10: Feature 12 added a DB check `orders_delivery_address_present` (delivery orders need `address_line1` and `city`), named the address fields "Address line 1/2" in `config/locales/en.yml` so errors match the labels, and moved the "Free" fee text into `UiHelper#format_fee`.
2026-12-11: Feature 14 added an email check: `CheckoutsController` (`redirect_unless_email_confirmed`) and `Orders::PlaceOrder` (`UNCONFIRMED_EMAIL`) refuse users whose email is not confirmed; the cart and order stay unchanged.
2026-12-11: The checkout name field showed both "can't be blank" and "is too short" when empty; `Order#customer_name` length now uses `allow_blank: true`. Spec in `spec/models/order_spec.rb`.
2026-12-17: The lead asked for a database rule that an order lists each item once, as the cart already did. Migration `AddUniqueIndexToOrderItemsOnOrderAndItem` adds a unique index on `order_items (order_id, item_id)` and drops the single `order_id` index, which the pair now covers. `Order#each_item_listed_once` checks the unsaved lines in memory, so a repeat gives a validation error (which `Orders::PlaceOrder` already reports) instead of `ActiveRecord::RecordNotUnique` and a 500. A `validates :item_id, uniqueness:` on `OrderItem` was rejected: while the order is new its lines are not in the database yet, so that query finds nothing and costs one query per line. Specs in `spec/models/order_spec.rb`, `spec/models/order_item_spec.rb` (the database refuses a repeat with validations skipped) and `spec/migrations/order_items_unique_index_migration_spec.rb`.
2026-12-17: The lead asked that model limits be guaranteed in the database too, everywhere or nowhere. Migrations `AddUpperLimitChecksToItemsAndCartItems` (price at most 1,000,000 cents, cart quantity at most 20) and `AddLengthChecksToTextColumns` (`char_length` checks on every text column that has a model length rule, like `users_name_length`) added 12 CHECK constraints. Columns without a model limit stay unlimited. Comments next to each limit say a change now needs a migration too. Specs in `spec/models/database_limits_spec.rb` and `spec/migrations/database_limit_checks_migration_spec.rb`.
2026-12-17: Money columns are `bigint` (lead's request). A 4-byte integer stops at $21,474,836.47; current limits keep an order near $6,000,003 at most, but only through settings kept elsewhere. Migration `ChangeMoneyColumnsToBigint` widened `items.price_cents`, `order_items.unit_price_cents` and `line_total_cents`, and `orders.subtotal_cents`, `delivery_fee_cents` and `total_cents`; NOT NULL and the checks are unchanged. No Ruby change. Specs in `spec/models/money_columns_spec.rb` and `spec/migrations/money_columns_bigint_migration_spec.rb`.
