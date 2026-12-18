# 06: Cart

Status: done | Date: 2026-12-09 | Branch: set by developer
Requirement: [06-cart.md](../requirements/06-cart.md)

## 1. What was done
Guests and customers can add items to a cart from the menu cards and the item page, change quantities, and remove lines, all without full page reloads.
The header shows a live item count and small screens get a sticky "View cart (N) - $X.XX" bar. Sold out or retired items already in a cart are marked and block checkout. When a guest logs in or signs up, the guest cart is merged into the account cart. A rake task deletes old guest carts.

## 2. How it works
1. Browser sends `POST /cart_items` with `cart_item[item_id]` (and `quantity` on the item page). `routes.rb` sends it to `CartItemsController#create`.
2. `current_cart` comes from the concern `app/controllers/concerns/current_cart.rb` (included in `ApplicationController`). Logged in: `current_user.cart`. Guest: the cart whose token is in `session[:cart_token]`. No cart yet: an unsaved `Cart.new`, so page views never create rows.
   Concern: a module that adds shared methods and callbacks to controllers.
3. `Cart#add_item` (`app/models/cart.rb`) saves a new cart and its first line in one transaction, or adds to an existing line, capped at `max_quantity_per_line`. `CartItem` validations reject bad quantities, unpurchasable items ("This item is sold out.") and a full cart.
4. On success a guest's token is saved in the session. `create.turbo_stream.erb` replaces the header link and mobile bar and appends a toast.
   Turbo Stream: a small HTML response that tells Turbo which page elements to replace, append or remove.
5. `PATCH /cart_items/:id` (stepper on `/cart`, `quantity_controller.js` waits 400ms) and `DELETE` load the line with `current_cart.cart_items.find`, so another person's line is a 404. They redraw only the line total, summary and badge.
6. Login: on the next request, a `before_action` sees a signed-in user plus `session[:cart_token]` and calls `Carts::MergeGuestCart` (`app/services/carts/merge_guest_cart.rb`), then deletes the token.

## 3. Files and database
- Created: `app/models/cart.rb`, `cart_item.rb` (lines, totals, problem lines, purge); `controllers/concerns/current_cart.rb`, `carts_controller.rb`, `cart_items_controller.rb` (current cart, merge hook, cart page, add/update/remove).
- Created: `app/services/carts/merge_guest_cart.rb` : merge in a transaction with a row lock. `lib/tasks/carts.rake` : `carts:purge_stale`.
- Created: `app/views/carts/` (`show`, `_contents`, `_line`, `_summary`, `_header_link`, `_mobile_bar`), `app/views/cart_items/*.turbo_stream.erb`, `app/views/shared/_toast.html.erb`, `app/javascript/controllers/quantity_controller.js`.
- Changed: `config/routes.rb` (cart routes), `application_controller.rb` (includes `CurrentCart`), `config/initializers/dinner_dash.rb` (`guest_cart_expiry_days = 30`).
- Changed (earlier features): `item.rb` (`purchasable?`, `on_menu?`; the `purchasable` scope now also needs an active category), `user.rb` (`has_one :cart`), `_header` and `layouts/application` (live cart link, mobile bar), `_flash` (uses `_toast`, container id `flash_messages`), `items/_card`, `items/show` (Add controls wired), `items/_image` (`variant` and letter size options), `UiHelper` (`minus` icon).
- Database: `CreateCarts` (`user_id` nullable FK with unique index, `token` unique, index on `updated_at`, check `carts_owner_present`), `CreateCartItems` (`cart_id`, `item_id` FKs, `quantity` default 1 with check `> 0`, unique `[cart_id, item_id]`).
- Gems added: None.

## 4. Rules and edge cases
- Sold out, retired, or inactive-category items cannot be added or have their quantity changed. Already in a cart, they show a warning badge, are left out of the subtotal, and disable the checkout button until removed.
- Adding an item that is already in the cart adds to it and stops at 20. More than 30 different items: "Your cart is full."
- The cart always shows current prices. The badge counts every line; the subtotal counts only purchasable lines.
- A failed first add saves no cart. A stale or missing guest token simply means an empty cart. Merge: quantities add up (capped), unpurchasable lines are dropped, guest cart is deleted. If a line does not fit, everything rolls back, the token is dropped, and an alert asks the customer to add the items again.
- Logging out clears the session, so the guest cart starts empty; the account cart stays saved.

## 5. Decisions and assumptions
- No Pundit policy for carts: every line is loaded through `current_cart`, which is the access check (as the requirement says).
- The guest cart page stores itself as the return path (`store_location_for`), so logging in from the cart comes back to it.
- The "Checkout" button is shown disabled for logged in customers until feature 07 builds checkout. Removing a line has no confirm step: it is easy to undo by adding the item again.
- The mobile bar is hidden on the cart page (the summary shows the same numbers). `carts:purge_stale` logs its count instead of using `puts`.

## 6. Tests
Added `spec/models/cart_spec.rb`, `cart_item_spec.rb`, `spec/services/carts/merge_guest_cart_spec.rb`, `spec/requests/carts_spec.rb`, `cart_items_spec.rb`, `spec/system/cart_spec.rb`, `spec/tasks/carts_rake_spec.rb`, factories `carts`, `cart_items`; extended `item_spec`, `user_spec`.
Run: `bundle exec rspec`. Result: `184 examples, 0 failures` (agent run, Bullet quiet). RuboCop: 93 files, no offenses. Brakeman: 0 warnings.

## 7. Try it
1. `ruby bin/rails db:migrate` (already run), then `bin/dev`, open `http://localhost:3000` logged out.
2. Click "Add" on two cards and use "Add to cart" with quantity 3 on an item page; watch the badge and toast.
3. Open the cart, use minus/plus and Remove; remove everything to see the empty state.
4. Add items as a guest, click "Log in to check out", log in as `customer@dinnerdash.test`: you return to the cart with items merged.
5. As admin, mark a carted item unavailable: the cart marks it sold out and disables checkout. Below 768px, check the sticky "View cart" bar.

## 8. Say it to my lead
Carts are stored in the database: one per user, or one per guest found by a random token in the session. Nothing is created until the first add. Every change goes through model methods with validations and database constraints. Turbo Streams update only the badge, totals and toast. When a guest logs in, a service merges the guest cart in a locked transaction. Customers can only reach their own lines because every lookup goes through `current_cart`.

## Later changes
2026-12-09: Feature 07 turned the disabled "Checkout" button into a link to `/checkout/new` (still disabled while a line is blocked), added `Cart#checkout_problem`, `reload_lines` and `clear!`, and hid the mobile bar with `content_for :hide_mobile_cart_bar` instead of `current_page?(cart_path)`.
2026-12-10: Feature 12 found a cart line was wider than a 360px screen (stepper, total and Remove in one row). The controls row now wraps on phones and the lines column has `min-w-0`; from `sm` it is one row again.
2026-12-10: The purge now lives in `PurgeStaleCartsJob`; the rake task runs it with `perform_now`, and Solid Queue runs it every night at 4am Karachi time in production (`config/recurring.yml`). Spec: `spec/jobs/purge_stale_carts_job_spec.rb`.
2026-12-11: Feature 14: the cart summary shows a signed-in customer with an unconfirmed email the note "Confirm your email to place an order.", a disabled Checkout and a "Resend confirmation email" button. Sign up still signs in, so the guest cart merge is unchanged.
2026-12-17: The lead pointed out that the stale guest cart purge destroyed carts one at a time: per cart a SELECT of its lines, a DELETE per line plus a `touch` UPDATE of the cart, then the cart's DELETE. Migration `CascadeCartItemsOnCartDelete` recreates the `cart_items → carts` foreign key with `on_delete: :cascade` (cart lines are throwaway data; order foreign keys stay restricted). `Cart.purge_stale_guest_carts` is now `stale_guest_carts.in_batches.delete_all`: one SELECT of ids and one DELETE per 1,000 carts, the database removes the lines, and each DELETE repeats the stale condition, so a cart touched a moment ago is kept. It still returns the count for the job's log line. `has_many :cart_items` lost `dependent: :destroy`, so the merge's `guest_cart.destroy!` and a user's deletion also leave the lines to the database. Specs in `spec/models/cart_spec.rb` (2 queries for 3 carts with 6 lines, cascade on `delete` and `destroy!`) and `spec/migrations/cart_items_cascade_migration_spec.rb`.
2026-12-17: The lead asked that model limits be guaranteed in the database too, everywhere or nowhere. Migrations `AddUpperLimitChecksToItemsAndCartItems` (price at most 1,000,000 cents, cart quantity at most 20) and `AddLengthChecksToTextColumns` (`char_length` checks on every text column that has a model length rule, like `users_name_length`) added 12 CHECK constraints. Columns without a model limit stay unlimited. Comments next to each limit say a change now needs a migration too. Specs in `spec/models/database_limits_spec.rb` and `spec/migrations/database_limit_checks_migration_spec.rb`.

2026-12-18: `Cart#clear!` (called inside the order transaction) uses `cart_items.delete_all(:delete_all)` plus one `touch`: 2 queries for any cart, instead of `destroy_all`'s SELECT and one DELETE per line (plus the one batched touch: 7 queries for 5 lines, 32 for a full cart). Plain `cart_items.delete_all` would have set `cart_id` to NULL (has_many without `dependent:` nullifies) and hit the NOT NULL constraint. `CartItem` has no destroy callbacks, so nothing is skipped; a comment says to go back to `destroy_all` if one is added. Specs in `spec/models/cart_spec.rb`.
