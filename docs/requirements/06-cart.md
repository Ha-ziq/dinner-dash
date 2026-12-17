# 06: Cart

Depends on: 02, 05.

## Goal

Guests and logged in users can add items to a cart, change quantities and remove items. A guest cart is merged into the user's cart when they log in or sign up.

## Scope

In: Cart and CartItem models, current cart handling, cart page, add, update, remove with Turbo, header badge, mobile sticky bar, merge on login, stale cart cleanup task.
Out: checkout (07).

## Data model

Since 2026-12-17 the quantity maximum (`max_quantity_per_line`, 20) is also a database check, `cart_items_quantity_within_limit`.

### `carts`

| Column | Type | Rules |
|---|---|---|
| `user_id` | bigint | nullable, FK, unique index (one cart per user) |
| `token` | string | nullable, unique index (guest carts) |

- DB check constraint: `user_id IS NOT NULL OR token IS NOT NULL`.
- `belongs_to :user, optional: true`. `has_many :cart_items, dependent: :destroy`. (Changed 2026-12-17: no `dependent:` option; the `cart_items` foreign key has `on_delete: :cascade`, so the database deletes the lines with the cart.)
- Methods: `add_item(item, quantity)`, `update_quantity(item, quantity)`, `remove_item(item)`, `total_quantity`, `subtotal_cents`, `empty?`, `purchasable_lines`, `problem_lines` (lines whose item is unavailable or retired or whose category is inactive).

### `cart_items`

| Column | Type | Rules |
|---|---|---|
| `cart_id` | bigint | null: false, FK, index |
| `item_id` | bigint | null: false, FK, index |
| `quantity` | integer | null: false, default 1, check `> 0` |

- Unique index on `[cart_id, item_id]`.
- Validations: quantity integer between 1 and `max_quantity_per_line`. A cart has at most `max_cart_lines` lines.
- `line_total_cents` = quantity times current item price (cart always shows current prices).

## Current cart handling

- Concern `CurrentCart` included in `ApplicationController`, exposing `current_cart` as a helper:
  - Logged in: the user's cart (created on first add).
  - Guest: find by `session[:cart_token]`. Create a guest cart (random token with `SecureRandom.hex(16)`, saved in the session) only on the first add, never on page views.
  - When there is no cart yet, views should still work (count 0, empty state) without creating a DB row.
- Merge: a `before_action` in `ApplicationController` runs when a user is signed in and `session[:cart_token]` exists. It calls the service `Carts::MergeGuestCart.call(user:, token:)` then deletes the token from the session. Rules: quantities add up per item, capped at `max_quantity_per_line`, items that are no longer purchasable are dropped, guest cart is destroyed afterwards. Runs inside a transaction.
- Rake task `carts:purge_stale` deletes guest carts not updated for 30 days. Document how to run it (scheduling is out of scope).

## Routes

```
resource :cart, only: [:show]
resources :cart_items, only: [:create, :update, :destroy]
```

## Behavior

- Add (`POST /cart_items` with `item_id`, optional `quantity`, default 1): item must be purchasable (not retired, not unavailable, active category). If the item is already in the cart, add to its quantity (cap at the max). On success reply with a Turbo Stream: update the header badge and mobile bar, show a toast "Added to cart". HTML fallback redirects back with a notice. Failure shows an alert toast with a clear reason ("This item is sold out.").
- Update (`PATCH /cart_items/:id`): new quantity 1 to max. Reply with a Turbo Stream updating the line total, summary and badge. A quantity of 0 is not allowed here (use remove).
- Remove (`DELETE /cart_items/:id`): removes the line, updates the page. If the cart becomes empty show the empty state.
- Only the owner can touch their cart lines: always load through `current_cart.cart_items.find`.

## Cart page (`/cart`)

- Lines: thumbnail, name (links to item), unit price, quantity stepper (Stimulus `quantity` controller: minus, number, plus, submits after about 400ms), line total, remove button.
- Summary panel: subtotal, a line "Delivery fee is shown at checkout", and a "Checkout" button.
  - If the visitor is a guest the button says "Log in to check out" and goes to the login page (the cart page URL is stored so they return here after logging in, and the cart merges). Also show a smaller "Create an account" link.
- Problem lines (item sold out or retired): show them marked with a warning, excluded from subtotal and from checkout, with a "Remove" button. The checkout button is disabled while any problem line remains, with a short explanation.
- Empty state: "Your cart is empty." with a "Browse the menu" button.
- Header: cart link with count badge from `current_cart.total_quantity`. On mobile, a sticky bottom bar shows "View cart (N) - $X.XX" when the cart has items.
- Wire the "Add" controls on the menu cards and the item page (disabled in feature 05). The item page quantity selector sends its quantity.

## Tests

- Model: `Cart` methods, limits, `problem_lines`, `CartItem` validations, unique index behavior.
- Service: `Carts::MergeGuestCart` (sum, cap, drop unavailable, destroy guest cart, rollback on error).
- Request: add (guest and user), add unavailable or retired item, add twice, update bounds, remove, access to someone else's cart line is 404, badge and Turbo Stream responses, guest cart is not created on page view.
- System: guest adds items, logs in, cart still has them and is merged with an existing user cart.
- Rake task spec.

## Acceptance criteria

- [ ] Guests and users can add, change, and remove items with no full page reloads.
- [ ] Guest cart merges correctly on login and on sign up.
- [ ] Unavailable and retired items cannot be added, and block checkout if already in the cart.
- [ ] Nobody can see or change another person's cart.
- [ ] Badge and mobile bar always match the cart.
- [ ] Passes the UI checklist.
- [ ] Documentation step done: `docs/implementation/06-cart.md`, `INDEX.md`, `architecture.md`, end-of-task report.
