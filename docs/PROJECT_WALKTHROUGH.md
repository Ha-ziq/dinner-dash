# Dinner Dash: project walkthrough

This document explains the whole app in simple English, so you can present it and answer questions about it. For details on one feature, open its note in `docs/implementation/`. For the exact current models, routes and settings, see `docs/architecture.md`.

---

## 1. The app in one paragraph

Dinner Dash is an online ordering site for one restaurant. Anyone can browse the menu, search it, filter it by category and put items in a cart. To check out, a visitor logs in or creates an account; their guest cart moves into their account. They choose delivery (with a $3.00 fee) or pickup, enter their details and place the order. The customer can then follow the order's status and cancel it while the kitchen has not started. Admins manage categories and items (with photos), move orders from "ordered" to "preparing" to "completed" (or cancel them), and see a dashboard with orders, sales and top items. There are no online payments yet: an order is a promise to pay at delivery or pickup.

---

## 2. Architecture overview

### 2.1 The models

```
User ──< Order ──< OrderItem >── Item >── Category
  │                                ^
  └── Cart ──< CartItem ───────────┘
```

- **User**: a customer or an admin (`role` enum). Signs in with Devise.
- **Category**: a menu section (Starters, Mains...). Can be hidden with `active: false`.
- **Item**: a dish with a price in cents, a status (`available`, `unavailable` = sold out, `retired` = off the menu) and one photo.
- **Cart / CartItem**: what someone wants to buy. One cart per user, or one per guest found by a random token in the session.
- **Order / OrderItem**: a placed order. Order items copy the item's name and price at order time, so old orders never change when the menu changes.

Money is always stored as whole cents in integer columns, never as floats.

### 2.2 How a request flows

```
Browser
   │  GET /orders/42
   ▼
config/routes.rb ──── finds the controller and action
   │
   ▼
OrdersController#show
   │  1. before_action authenticate_user!   (Devise: logged in?)
   │  2. current_user.orders.find(42)       (scoping: only my orders)
   │  3. authorize @order                   (Pundit: OrderPolicy#show?)
   ▼
Model (Order)  <──>  PostgreSQL
   │
   │  (actions that change several records call a service instead,
   │   for example Orders::PlaceOrder or Orders::ChangeStatus)
   ▼
View (app/views/orders/show.html.erb + partials + helpers)
   │
   ▼
HTML back to the browser (or a Turbo Stream that updates part of the page)
```

The rules of the project: controllers stay thin (load, authorize, call, respond), business steps live in services, reusable queries are model scopes, formatting lives in helpers, and views contain no queries.

### 2.3 Where things live

| Folder | What is in it |
|---|---|
| `app/controllers`, `app/controllers/admin` | Request handling. Every admin controller inherits `Admin::BaseController` |
| `app/models` | Validations, associations, scopes, small domain methods |
| `app/services` | Multi-step actions: `Carts::MergeGuestCart`, `Orders::PlaceOrder`, `Orders::ChangeStatus` |
| `app/queries` | `Dashboard::Stats`, the dashboard's read-only numbers |
| `app/policies` | Pundit rules: who may do what |
| `app/helpers` | `format_price`, badges, icons, small view logic |
| `app/javascript/controllers` | Small Stimulus behaviors (dropdown, quantity stepper, search debounce...) |
| `app/views/shared` | Header, footer, toasts, page header, empty state, pagination, confirm dialog |
| `config/initializers/dinner_dash.rb` | Settings: restaurant name, currency, delivery fee, limits |
| `db/seeds` | Admin and sample customer, the demo menu with photos, demo orders |

---

## 3. The three main user flows

### 3.1 A guest becomes a customer and places an order

1. **Browse.** `GET /` goes to `MenuController#index`. It reads `category`, `q` (search) and `sort` from the URL, builds the list with model scopes (`Item.on_menu.in_category(...).search(...).sorted_for_menu(...)`) and paginates 12 per page with Pagy. The filter form targets a Turbo Frame (`menu_results`), so only the results area reloads. `search_controller.js` waits 300ms after typing.
2. **Add to cart.** The "Add" button posts to `POST /cart_items` (`CartItemsController#create`). The `CurrentCart` concern finds the cart; a guest gets a new cart with a random token saved in the session. `Cart#add_item` saves the cart and line in one transaction. The reply is a Turbo Stream (`cart_items/create.turbo_stream.erb`) that updates the header count and shows the "Added to cart." toast.
3. **Sign up.** On `/cart` the guest clicks "Create an account". `CartsController#show` stored `/cart` as the place to return to. Devise creates the user (always a customer; `role` is never accepted from the form).
4. **Cart merge.** On the next request, `CurrentCart` sees a signed-in user who still has a guest token and calls `Carts::MergeGuestCart`. It locks the guest cart, adds the lines that can still be ordered to the user's cart (quantities added and capped at 20) and deletes the guest cart, all in one transaction.
5. **Checkout.** `GET /checkout/new` (`CheckoutsController#new`) requires login and a cart that can be ordered. `fulfillment_toggle_controller.js` hides the address for pickup and swaps the fee and total.
6. **Place order.** `POST /checkout` calls `Orders::PlaceOrder`. In one transaction it locks the cart row (so a double click cannot make two orders), reads the lines again, snapshots names and prices into order items, computes subtotal, fee and total on the server, saves the order (random `DD-YYMMDD-XXXXX` number) and empties the cart. The browser is redirected to `/orders/:id`.

Files: `menu_controller.rb`, `cart_items_controller.rb`, `concerns/current_cart.rb`, `models/cart.rb`, `services/carts/merge_guest_cart.rb`, `checkouts_controller.rb`, `services/orders/place_order.rb`, `views/checkouts/new.html.erb`.

### 3.2 A customer cancels an order

1. `GET /orders` (`OrdersController#index`) lists `current_user.orders`, newest first, 10 per page.
2. `GET /orders/:id` shows items, totals and a status timeline (`orders/_status_steps`).
3. The "Cancel order" button is shown only when `OrderPolicy#cancel?` allows it (owner and status `ordered`). Clicking it opens the app's own confirm dialog (`confirm_dialog_controller.js`).
4. `PATCH /orders/:id/cancel` loads the order through `current_user.orders` (another user's order gives a 404), authorizes it, and calls `Orders::ChangeStatus.call(order:, to: :cancelled, actor: current_user)`.
5. The service locks the order row, checks the transition table and the actor, saves `status` and `cancelled_at`, and returns a result. The controller redirects with a notice or the service's error message.

Files: `orders_controller.rb`, `policies/order_policy.rb`, `services/orders/change_status.rb`, `views/orders/`.

### 3.3 An admin processes an order

1. The admin logs in and lands on `/admin` (the dashboard). "Waiting orders" links to `/admin/orders?status=ordered`.
2. `Admin::OrdersController#index` loads orders through `policy_scope(Order)`, filters by status tab and search (order number, customer name or email), paginates 20 per page and counts items with one grouped query.
3. "Start preparing" posts `PATCH /admin/orders/:id/update_status` with `status=preparing`. The controller calls `Orders::ChangeStatus` with the admin as actor.
4. The reply is one Turbo Stream (`update_status.turbo_stream.erb`) that replaces the badge, the quick action button and the tab counts, and shows a toast. The page does not reload.
5. On the order page the admin can "Mark completed" or "Cancel order" (with a confirm). Completed and cancelled orders cannot change again.

Files: `admin/base_controller.rb`, `admin/orders_controller.rb`, `services/orders/change_status.rb`, `views/admin/orders/`, `helpers/admin/orders_helper.rb`.

---

## 4. Why each major tool was chosen

| Tool | What it does here | Why | Alternative |
|---|---|---|---|
| **Devise** | Sign up, log in, remember me, password reset | Mature, secure defaults (bcrypt, paranoid reset messages), saves weeks of work | Rails 8's built-in authentication generator (less ready-made: no sign up or remember-me screens) or writing it with `has_secure_password` |
| **Pundit** | Who may do what (`OrderPolicy`, `AdminPolicy`...) | Plain Ruby classes, one per model, easy to test; `verify_authorized` catches a forgotten check | CanCanCan (one big ability file, more magic) or hand-written `if current_user.admin?` checks |
| **Hotwire (Turbo + Stimulus)** | Partial page updates (filters, cart, status changes) and small JS behaviors | Comes with Rails, keeps HTML on the server, very little JavaScript | React or Vue with a JSON API: more code, two apps to maintain |
| **Tailwind CSS** | All styling, with shared component classes | Fast to build a consistent design; tokens in one file | Bootstrap (looks generic) or hand-written CSS |
| **RSpec** (+ FactoryBot, Capybara, shoulda-matchers) | 450 tests: models, requests, services, policies, system flows | Readable specs, factories with traits, browser-like system tests | Minitest (Rails default, also fine) with fixtures |
| **Active Storage** | Item photos, resized to 200px and 600px with libvips | Built into Rails, variants and validations included | Shrine or CarrierWave gems, or storing image URLs |
| **Pagy** | Pagination | Very fast and light | Kaminari or will_paginate (heavier) |
| **PostgreSQL** | Database | Check constraints, case-insensitive unique indexes, time zone functions for the dashboard | MySQL or SQLite (SQLite is weaker for concurrent writes and locks) |

---

## 5. Order status rules and how they are enforced

```
ordered ──> preparing ──> completed
   │            │
   └────────────┴──────> cancelled
```

- The table lives in one place: `Order::STATUS_TRANSITIONS`. `Order#can_transition_to?` reads it.
- Every status change goes through `Orders::ChangeStatus`. Controllers never set `status` themselves, and `status` is never accepted from forms.
- **Customers** can only cancel their **own** order, and only while it is `ordered`. Once the kitchen starts, they see "Please contact the restaurant to cancel."
- **Admins** can make any allowed move (start preparing, complete, cancel from ordered or preparing).
- `completed` and `cancelled` are final.
- The service locks the order row (`with_lock`). If a customer cancels while an admin clicks "Start preparing", the two requests run one after the other and the second sees the new status, so the rules cannot be broken by a race.
- Each status saves its time (`preparing_at`, `completed_at`, `cancelled_at`); the timeline shows them.
- PostgreSQL also checks that `status` is one of the four values.

---

## 6. How security is handled

- **Authentication (who are you?)**: Devise. Checkout, orders and the whole admin area call `authenticate_user!`. Password reset messages are "paranoid": they never reveal whether an email has an account.
- **Authorization (are you allowed?)**: Pundit. `Admin::BaseController` authorizes `AdminPolicy#access?` before every admin action and runs `verify_authorized` after, so a new admin action without a check fails loudly. Customers on `/admin` are redirected with "You are not allowed to do that."
- **Scoping (is it yours?)**: customer pages load `current_user.orders.find(id)`; cart lines load through `current_cart`. Asking for someone else's record gives a 404, not their data. This is tested in the request specs.
- **Strong parameters**: every form uses `params.expect` with a fixed list. Checkout accepts only `Order::CHECKOUT_FIELDS`; totals, prices, status and role are always set by the server. Sending `role=admin` at sign up does nothing.
- **Roles**: new accounts are always customers. Admins are created only by the seeds or the console.
- **Database rules**: check constraints back the important rules (positive prices and quantities, totals that add up, valid statuses, delivery orders need an address), so even a bug or console mistake cannot save bad data.
- **Other**: CSRF protection on, ERB escaping on (no `html_safe` or `raw`), search uses `sanitize_sql_like` and bind parameters, uploads are limited to PNG, JPEG and WebP up to 5 MB. Brakeman reports 0 warnings and bundler-audit 0 known vulnerable gems. `config/master.key` and `.env` files are git ignored.

---

## 7. A 10 minute demo script

Before: run `ruby bin/rails db:reset`, start `bin/dev`, open two browser windows (one normal, one private).

| Time | Do | Say |
|---|---|---|
| 0:00 | Open the menu | "This is the storefront: one restaurant, 34 dishes in 8 categories." |
| 0:45 | Click a category chip, type "pizza", change the sort | "Filters update only the results with a Turbo Frame. The URL changes, so the back button and sharing work." |
| 1:30 | Open an item, then add two dishes from the menu | "The cart count and the toast update without a reload. That is a Turbo Stream." |
| 2:15 | Open the cart, change a quantity with + and - | "Guests have a real cart in the database, found by a random token in their session." |
| 3:00 | Click "Create an account" and sign up | "A new account is always a customer. After sign up I come back to my cart, and the guest cart was merged into my account." |
| 4:00 | Checkout: switch delivery and pickup, submit with a missing phone, fix it, place the order | "Errors show under each field and keep what I typed. The server works out the totals; prices sent from the browser are ignored." |
| 5:15 | On the order page, show the timeline, then cancel the order | "A customer can cancel only while the order is waiting. The rule lives in one service that locks the order row." |
| 6:15 | In the private window, log in as the admin, open the dashboard, switch to 7 days | "Waiting orders link to the list. Sales count only completed orders, on the day they were completed. Every number is one query." |
| 7:15 | Open Orders, click "Start preparing" on a waiting order, then open it and "Mark completed" | "Status changes update the row, the badge and the tab counts with one Turbo Stream." |
| 8:15 | Items: edit a price, retire an item, show the menu again | "Items are retired, never deleted, so old orders still show what was bought and at what price." |
| 9:00 | Try `/admin` as the customer | "Customers are redirected. Every admin action is authorized by Pundit, and a missing check fails the test suite." |
| 9:30 | Show `bundle exec rspec` output (or the last run) | "450 tests: models, requests, services, policies and full browser flows. RuboCop, Brakeman and bundler-audit are clean." |

---

## 8. Questions your lead might ask

1. **Why store money in cents?** Floats cannot store 0.1 exactly, so sums drift. Integers in cents are exact; `format_price` turns them into "$12.50" for display.
2. **What stops a customer from changing the price in the browser?** The server ignores prices and totals from the form. `Orders::PlaceOrder` reads prices from the database and computes the total; PostgreSQL also checks `total = subtotal + fee`.
3. **What if someone clicks "Place order" twice?** The service locks the cart row. The second request waits, then finds the cart empty and fails with a message, so only one order is created.
4. **Why copy the item name and price into order items?** So an old order still shows what was paid when the menu changes or an item is retired.
5. **Why retire items instead of deleting them?** Order items point to items. Deleting would break old orders, so the foreign key is `on_delete: :restrict`.
6. **How do you stop a customer from seeing another customer's order?** Customer pages load orders through `current_user.orders`, so other ids give a 404. Pundit checks the action on top. Request specs test both.
7. **What is the difference between authentication and authorization here?** Devise answers "who are you?"; Pundit answers "may you do this?"
8. **Why a service object for status changes?** The rule is used by customers and admins, needs a lock, and sets a timestamp. One service keeps it in one place and makes it easy to test.
9. **What is Turbo doing?** Turbo Frames reload one part of a page (menu results, admin order list); Turbo Streams send small HTML updates after an action (cart count, status badge). No JSON API is needed.
10. **How do you avoid N+1 queries?** `includes` where views loop (items with photos, orders with users), one grouped query for item counts, and Bullet raises an error in tests if an N+1 appears.
11. **How are dashboard days calculated?** In the restaurant's time zone (Karachi). PostgreSQL converts the UTC times to local dates, so an order at 00:30 local counts on the right day.
12. **Why do sales only count completed orders?** An open order may still be cancelled, so it is not money yet. Sales count on the day the order was completed.
13. **How is the guest cart kept across login?** The guest cart's random token is in the session. After login, `Carts::MergeGuestCart` moves the lines into the user's cart in a transaction and deletes the guest cart.
14. **Can a user make themselves admin?** No. `role` is not in the permitted params, new users default to customer, and the database only accepts 0 or 1.
15. **Weak spot: there are no payments.** Orders are pay on delivery or pickup. Payments are planned in requirement 13.
16. **Weak spot: no emails for orders.** Feature 10 (order emails) was skipped, so customers are not notified when the status changes. Only password reset emails exist.
17. **Weak spot: no login rate limiting or account lockout.** Devise `lockable` is off and there is no `rate_limit`. Someone could try many passwords. Rails 8's `rate_limit` on the sessions controller would be a small fix.
18. **Weak spot: what about old guest carts?** `carts:purge_stale` deletes guest carts after 30 days, but nothing runs it on a schedule yet.
19. **Weak spot: one restaurant and one time zone.** The name, fee and time zone are settings, not data. Supporting several restaurants would need a `Restaurant` model on every table.
20. **What would you test better?** System specs run with `rack_test`, without real JavaScript, so Stimulus behaviors (debounce, quantity stepper, fulfillment toggle) are checked by hand in the browser, not automatically. A JavaScript driver (Selenium or Cuprite) would cover them.

Other known limitations: photos are stored on the local disk (fine for development, not for several servers); there are no taxes, discounts or stock counts; users cannot delete their account; demo orders in the seeds are written directly instead of through `Orders::PlaceOrder`, because that service always uses the current time.

---

## 9. Ideas for future work

- **Payments** with Stripe Checkout and a `paid_at` column (requirement 13).
- **Order emails** (feature 10): confirmation and status updates with Action Mailer and a background job.
- **Rate limiting**: Rails `rate_limit` on login, sign up and password reset; or Devise `lockable`.
- **Taxes and discounts**: tax rate in settings, promo codes as a model, all still computed in `Orders::PlaceOrder`.
- **Reviews and ratings** on items, only from customers with a completed order.
- **Caching**: fragment caching for menu cards, keyed on the item and its photo.
- **Scheduling**: run `carts:purge_stale` every night with Solid Queue recurring jobs.
- **Live updates**: Turbo Stream broadcasts so the admin list shows new orders without a reload.
- **Cloud storage** for photos (Amazon S3 or similar) before running more than one server.
- **JavaScript system tests** for the Stimulus behaviors.
