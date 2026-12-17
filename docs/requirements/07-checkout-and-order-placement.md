# 07: Checkout and order placement

Depends on: 06.

## Goal

A logged in customer turns their cart into an order, choosing delivery or pickup.

## Scope

In: Order and OrderItem models, checkout page, `Orders::PlaceOrder` service, order number, confirmation page.
Out: status changes and cancel (08), emails (10), payments (13).

## Data model

Since 2026-12-17 every length rule on `orders` (customer name 2–60, phone 7–20, address lines and city 100, postal code 20, notes 300) is also a database check named `orders_<column>_length`.

### `orders`

| Column | Type | Rules |
|---|---|---|
| `user_id` | bigint | null: false, FK, index |
| `order_number` | string | null: false, unique index |
| `status` | integer | null: false, default 0, index |
| `fulfillment_type` | integer | null: false |
| `customer_name` | string | null: false |
| `phone` | string | null: false |
| `address_line1`, `address_line2`, `city`, `postal_code` | string | nullable, required for delivery |
| `notes` | text | optional, max 300 |
| `subtotal_cents`, `delivery_fee_cents`, `total_cents` | bigint (integer before 2026-12-17) | null: false, >= 0 |
| `placed_at` | datetime | null: false |
| `preparing_at`, `completed_at`, `cancelled_at` | datetime | nullable (used in 08 and 09); tied to `status` by DB checks since 2026-12-17: `completed_at` set exactly when completed, `cancelled_at` exactly when cancelled, `preparing_at` none while ordered and required when preparing or completed (either way when cancelled), and each time not earlier than the step before it |

- `enum :status, { ordered: 0, preparing: 1, completed: 2, cancelled: 3 }, default: :ordered, validate: true`
- `enum :fulfillment_type, { delivery: 0, pickup: 1 }, validate: true`
- `belongs_to :user`, `has_many :order_items, dependent: :destroy` (orders are never destroyed by the app).
- Validations: customer_name present (2 to 60), phone present and format `/\A[0-9+\-\s()]{7,20}\z/`, address_line1 and city required when delivery, totals consistent (`total = subtotal + delivery_fee`), at least one order item.
- `order_number` format `DD-YYMMDD-XXXXX` where `XXXXX` is 5 random uppercase letters and digits, generated once on create, retried on collision. Never based on the id.
- Scopes: `recent` (newest first), `with_status`.

### `order_items`

| Column | Type | Rules |
|---|---|---|
| `order_id` | bigint | null: false, FK, unique index with `item_id` (one line per item in an order; added 2026-12-17) |
| `item_id` | bigint | null: false, FK (restrict), index |
| `item_name` | string | null: false, snapshot of the name |
| `unit_price_cents` | bigint (integer before 2026-12-17) | null: false, check `> 0`, snapshot of the price |
| `quantity` | integer | null: false, check `> 0` |
| `line_total_cents` | bigint (integer before 2026-12-17) | null: false |

An item appears at most once per order, like a cart line; the quantity holds the count. The database enforces it with the unique index on `(order_id, item_id)`, and `Order` checks it before saving ("An order can list each item only once.").

## Routes

```
resource :checkout, only: [:new, :create]     # /checkout/new and POST /checkout
resources :orders, only: [:show]              # /orders/:id (index and cancel come in 08)
```

## Checkout rules

- Login required. Guests are sent to login and return to checkout.
- Redirect to the cart with an alert if the cart is empty or has any problem line.
- Delivery fee: `delivery_fee_cents` from settings when delivery, 0 when pickup. No tax.

## Checkout page

- Two column layout on desktop (form left, order summary right), stacked on mobile with the summary first and collapsible.
- Form fields: fulfillment type (two radio options shown as clear selectable choices: "Delivery" with the fee, "Pickup" free), name (prefilled from the user), phone, address line 1, address line 2 (optional), city, postal code (optional), notes (optional, with a character counter).
- Stimulus `fulfillment_toggle` controller: shows address fields only for delivery, updates the fee and total in the summary live. The server is still the source of truth and re-validates everything.
- Summary: item lines with quantities and line totals, subtotal, delivery fee, total.
- Submit button "Place order" with `data-turbo-submits-with`. Double submit must not create two orders.

## Service: `Orders::PlaceOrder`

`Orders::PlaceOrder.call(user:, cart:, params:)` returns a result with `success?`, `order`, `errors`.

Inside one database transaction:
1. Reload the cart lines with their items. Lock the cart row to stop double submits.
2. Fail if the cart is empty or any line is not purchasable (item retired, unavailable, or category inactive).
3. Build the order with the form fields, compute totals on the server (never trust totals from the browser), copy name and current price into each order item.
4. Save order and items. Destroy the cart lines.
5. Return the order.

If anything fails nothing is saved (rollback) and the cart stays as it was. The controller re-renders the form with errors (status 422) or redirects to the order page with the notice "Your order is placed. Order {number}." (`status: :see_other`).

## Order page (`/orders/:id`, confirmation view for now)

Shows order number, status badge, placed time, fulfillment details, items, totals. Customers can open only their own orders: load through `current_user.orders.find`, which gives 404 for anyone else. (08 extends this page.)

## Tests

- Model: validations, conditional address rules, order number format and uniqueness, enum values, totals consistency.
- Service: success (snapshots, totals, delivery fee, cart cleared), empty cart, retired or unavailable item, price change after adding to cart (order uses current price), rollback on failure, double call does not create two orders.
- Request: checkout requires login, redirects on empty or problem cart, invalid input gives 422 with errors, success redirects, totals tampering in params is ignored, another user's order is 404.
- System: full flow from menu, add to cart, log in, checkout as delivery and as pickup.
- Factories: `:order` with `:with_items`, traits per status and fulfillment.

## Acceptance criteria

- [ ] A logged in customer can place a delivery or pickup order and sees the confirmation page.
- [ ] Order items keep name and price snapshots, totals are computed on the server.
- [ ] No partial or duplicate orders can be created.
- [ ] Customers cannot open other people's orders.
- [ ] Checkout UI follows the guidelines and works on mobile.
- [ ] Documentation step done: `docs/implementation/07-checkout-and-order-placement.md`, `INDEX.md`, `architecture.md`, end-of-task report.
