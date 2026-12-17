# Architecture: Dinner Dash

This file describes the app as it is RIGHT NOW. The agent updates it after every feature (see `docs/instructions.md` section 2.3). If something here does not match the code, fix this file.

Last updated: 2026-12-17 (security review fix C: item images at most 6000 x 6000 pixels; security review fix B: Content Security Policy enforced; security review fix A: log filters, per-address email throttle, host allowlist, unused frameworks removed; money columns are bigint; retired items no longer reserve their names; database checks for every model limit; cart lines cascade with their cart; status time checks on `orders`; unique `order_items (order_id, item_id)`; feature 15: account lock, idle timeout and Rack::Attack limits; custom member routes replaced by nested resources; items and categories are many to many through `categorizations`)
Features: 01 - Project setup (done; follow ups closed 2026-12-10); 02 - Authentication (done; migration applied; 26 RSpec examples pass; browser authentication and UI checks confirmed); 03 - Authorization and admin area (done; developer confirmed frontend works; 38 RSpec examples pass); 04 - Categories and items (admin) (done; 80 RSpec examples pass; developer confirms frontend, image transformation, and keyboard navigation); 05 - Storefront menu (done; 103 RSpec examples pass; developer confirms frontend); 06 - Cart (done; migrations applied; 184 RSpec examples pass); 07 - Checkout and order placement (done; migrations applied; 257 RSpec examples pass; developer confirms frontend); 08 - Customer orders (done; no migration; 335 RSpec examples pass); 09 - Admin order management (done; no migration; 398 RSpec examples pass; developer confirms status changes work in the browser); 10 - Order emails (done; no migration; 476 RSpec examples pass; email previews checked at 1280px and 360px; developer confirmed real Gmail delivery); 11 - Admin dashboard (done; migration applied; 435 RSpec examples pass; checked in the browser at 1280px and 360px); 12 - Polish and hardening (done; migration applied; 450 RSpec examples pass; audited in the browser at 360, 768 and 1280px); 14 - Email confirmation (done; migration applied; 519 RSpec examples pass; sign up to confirmation to checkout run on the development server)

---

## 1. Environment

| Item | Value |
|---|---|
| Ruby | 4.0.10 |
| Rails | 8.1.4.1 |
| PostgreSQL | 19.0 |
| Node needed? | No; JavaScript uses importmap and Tailwind builds with tailwindcss-rails |
| Time zone setting | `config.time_zone = "Karachi"` (Pakistan Standard Time, UTC+5, tz name `Asia/Karachi`) in `config/application.rb`; the database stores UTC. All dashboard ranges and daily rows use this zone. If the restaurant moves, set its real zone in `config.time_zone` |

## 2. Gems in use (and why)

(Add a row per gem as it is added. Format: gem, group, reason, feature number.)

| Gem | Group | Why | Feature |
|---|---|---|---|
| foreman | Installed by generated `bin/dev` when missing | Runs the development processes listed in `Procfile.dev` | Generated |
| rails | default | Web framework and application components | Generated |
| pg | default | PostgreSQL database adapter | Generated |
| propshaft | default | Serves compiled assets | Generated |
| puma | default | Web server | Generated |
| importmap-rails | default | Loads JavaScript without a Node build step | Generated |
| turbo-rails | default | Provides Turbo navigation and interactions | Generated |
| stimulus-rails | default | Provides small browser behaviors | Generated |
| tailwindcss-rails | default | Builds Tailwind CSS | Generated |
| tzinfo-data | Windows, JRuby | Supplies time zone data on Windows and JRuby | Generated |
| solid_cache | default | Rails cache adapter | Generated |
| solid_queue | default | Rails job adapter | Generated |
| bootsnap | default | Speeds up Ruby and Rails boot | Generated |
| kamal | default, not required | Rails deployment tooling | Generated |
| thruster | default, not required | Adds HTTP asset serving support to Puma | Generated |
| image_processing | default | Processes Active Storage image variants; needs system libvips. 2.3.x since feature 12 (security advisory in 1.14) | 01, 12 |
| ruby-vips | default | The Ruby connector to libvips; image_processing 2.x no longer installs it itself | 12 |
| devise | default | Authentication; `lockable` and `timeoutable` since feature 15 | 01 (installed), 02 (used), 14, 15 |
| rack-attack | default | Middleware that throttles requests per IP and per login email before the router (`config/initializers/rack_attack.rb`); counts in `Rails.cache` | 15 |
| pundit | default | Authorization for feature 03 | 01 |
| pagy | default | Pagination for list pages | 01 |
| rspec-rails | development, test | Rails-aware test runner and helpers | 01 |
| factory_bot_rails | development, test | Builds test records through factories | 01 |
| faker | development, test | Generates sample values for factories and seeds | 01 |
| bullet | development, test | Detects N+1 queries | 01 |
| debug | development, test | Ruby debugging support | Generated |
| bundler-audit | development, test | Checks locked gems for known vulnerabilities | Generated |
| brakeman | development, test | Scans Rails code for security issues | Generated, retained |
| rubocop-rails-omakase | development, test | Applies the Rails Omakase Ruby style rules | Generated, retained |
| letter_opener | development | Opens development email deliveries in a browser (unless `SMTP_USERNAME` is set) | 01, 10 |
| dotenv | development | Loads the git-ignored `.env` file (local SMTP login) into `ENV` at boot; never overrides variables already set. Not loaded in test or production | 10 |
| web-console | development | Provides the Rails development exception console | Generated |
| shoulda-matchers | test | Adds concise Rails model matchers | 01 |
| capybara | test | Supports browser-style system tests | 01 |

## 3. Data model

`db/schema.rb` reflects the applied user, Active Storage, category, item, categorization, cart, cart item, order and order item migrations. Rails also has separate cache and queue schemas for its Solid adapters (the cable schema went with Action Cable on 2026-12-17).

| Model | Table | Important fields and rules |
|---|---|---|
| `User` | `users` | `name` is required and 2–60 characters (length skipped when blank, so one message); `email` is required and unique; Devise stores `encrypted_password`, reset-token and rememberable fields, and since feature 14 the confirmable fields `confirmation_token` (unique index), `confirmed_at`, `confirmation_sent_at` and `unconfirmed_email` (a new address waiting for confirmation); accounts made before feature 14 were marked confirmed by its migration; since feature 15 the lockable fields `failed_attempts` (integer, not null, default 0), `unlock_token` (unique index) and `locked_at`; `role` is an integer enum (`customer: 0`, `admin: 1`) defaulting to customer; `has_many :orders, dependent: :restrict_with_error` (order history is never destroyed) |
| `Category` | `categories` | Required name (2–40; the length check skips blank names, so a blank name gets one message), generated unique slug, optional description, nonnegative position, and active flag; name uniqueness is case-insensitive; `has_many :categorizations, dependent: :restrict_with_error` (deletion is blocked while it holds items) and `has_many :items, through: :categorizations` |
| `Item` | `items` | In one or more categories: `has_many :categorizations` and `has_many :categories, -> { ordered }, through: :categorizations` (at least one is required, message "Categories must have at least one selected"); name is unique without regard to case among items that are not retired (partial unique index `index_items_on_lower_name_not_retired` on `lower(name)` `WHERE status <> 2`; retired names can be reused, and a restore that would duplicate a name is refused with an alert); optional description (max 500); image PNG, JPEG or WebP, at most 5 MB and 6000 x 6000 pixels (header read by libvips, new uploads only); price stored as positive `price_cents` up to 1,000,000 (the `price_cents` check is skipped when the typed `price` already has an error, so the form shows one price message; `config/locales/en.yml` names `price_cents` "Price"); name length check skips blank names; integer status enum `available`, `unavailable`, or `retired`; no delete route |
| `Categorization` | `categorizations` | The bridge between items and categories (many to many, since 2026-12-17): `item_id` and `category_id`, both `null: false` with foreign keys; index on `item_id`; unique index on `[category_id, item_id]` backed by a uniqueness validation; scope `with_active_category` |
| `Cart` | `carts` | Belongs to a user (optional) or has a guest `token`; DB check `carts_owner_present` needs one of them; unique `user_id` (one cart per user) and unique `token`; index on `updated_at` for the purge; `has_many :cart_items` without `dependent:` (the `cart_items` foreign key has `on_delete: :cascade`, so the database deletes the lines); `User has_one :cart, dependent: :destroy` |
| `Order` | `orders` | Belongs to a user; unique `order_number` `DD-YYMMDD-XXXXX` (random, made in `before_validation` on create, retried while taken); `status` enum `ordered/preparing/completed/cancelled` (default ordered) and `fulfillment_type` enum `delivery/pickup`, both `validate: true` and DB-checked; `customer_name` 2–60 (length skipped when blank, so one message); `phone` format `/\A[0-9+\-\s()]{7,20}\z/`; `address_line1` and `city` required for delivery and cleared for pickup; notes max 300; `subtotal_cents`, `delivery_fee_cents`, `total_cents` >= 0 with `total = subtotal + fee` checked in Rails and PostgreSQL; `placed_at` required; `preparing_at`, `completed_at` (indexed), `cancelled_at` are set by `Orders::ChangeStatus`; at least one order item; `has_many :order_items, dependent: :destroy` (the app never destroys orders); indexes on `user_id`, `status`, `placed_at`, `completed_at`; DB check `orders_delivery_address_present` (delivery needs `address_line1` and `city`); DB checks tie status to its times (`orders_completed_at_matches_status`, `orders_cancelled_at_matches_status`, `orders_preparing_at_matches_status`, `orders_status_times_in_order`), repeated as validations in the `OrderStatusTimes` concern; `config/locales/en.yml` names the address fields "Address line 1/2" in errors |
| `OrderItem` | `order_items` | Belongs to an order and an item (FK `on_delete: :restrict`); snapshots `item_name` and `unit_price_cents` (> 0) at ordering time; `quantity` > 0; `line_total_cents = unit_price_cents * quantity` checked in Rails and PostgreSQL; one line per item in an order: unique index on `(order_id, item_id)` (it also serves lookups by `order_id`), checked first in memory by `Order#each_item_listed_once` |
| `CartItem` | `cart_items` | Belongs to a cart (`touch: true`) and an item; `quantity` 1 to `max_quantity_per_line` (DB checks `> 0` and `cart_items_quantity_within_limit` `<= 20`); unique `[cart_id, item_id]`; item must be purchasable when saved; at most `max_cart_lines` lines per cart; `line_total_cents` uses the current price |

Storefront scopes: `Item.in_active_category` (a subquery on `categorizations`, so an item in two active categories is never returned twice), `Item.on_menu` (not retired and in at least one active category) with the matching `Item#on_menu?`, `Item.purchasable` (available and in at least one active category) with the matching `Item#purchasable?`, `Item.in_category(id or ids)` (subquery on `categorizations`), `Item#menu_categories` (its active categories by position; the item page links all of them, uses the first in the breadcrumb and takes related items from all of them), `Item.sorted_for_menu(key)` (keys `name`, `price_asc`, `price_desc`, unknown keys fall back to name), `Item.with_image` (preloads `image_attachment: :blob` for the menu, item page and admin items), and `Category.with_visible_items` (has at least one non-retired item, through `categorizations`).

Cart methods: `add_item`, `update_quantity`, `remove_item`, `lines` (lines with items and categories, loaded once), `lines_with_images` (cart page), `total_quantity`, `subtotal_cents` (purchasable lines only), `empty?`, `purchasable_lines`, `problem_lines`, `checkout_problem` (alert text for an empty or blocked cart, or nil), `reload_lines`, `clear!` (deletes the lines, keeps the cart), and `Cart.purge_stale_guest_carts`.

Order scopes and methods: `Order.recent` (newest `placed_at` first), `Order.placed_between(period)` and `Order.completed_between(period)` (dashboard ranges), `Order.not_cancelled` (from the enum), `Order.with_status(status)` (unknown statuses return all), `Order.search(term)` (joins users; order number, customer name or email, `ILIKE` with `sanitize_sql_like`), `Order.count_by_status` (one `GROUP BY`, every status plus `all`, works on any scope), `Order.item_counts_for(orders)` (`{ order_id => quantity }` in one grouped `SUM`), `Order.delivery_fee_cents_for(fulfillment_type)`, `Order.generate_order_number`, `Order::CHECKOUT_FIELDS` (the only fields a customer may send), `Order::STATUS_TRANSITIONS` (ordered -> preparing/cancelled, preparing -> completed/cancelled, completed and cancelled final) with `Order#next_statuses` and `Order#can_transition_to?`, `Order::STATUS_TIMESTAMPS` (status -> its time column), `Order#item_count` (total quantity), and `OrderItem.snapshot_of(cart_line)`.

Categories and items have database indexes and check constraints for uniqueness, positive prices, valid statuses, and nonnegative positions. Every model length or maximum is also a database check: `items_price_cents_within_limit` (`<= 1000000`, `Item::PRICE_LIMIT_CENTS`), `cart_items_quantity_within_limit`, and `char_length` checks named `<table>_<column>_length` on `categories.name`, `items.name`, `items.description`, `orders.customer_name`, `phone`, `address_line1`, `address_line2`, `city`, `postal_code`, `notes` and `users.name`. Columns without a model limit have none in the database. Changing a limit needs a model change and a migration. Items attach one Active Storage image; the model allows PNG, JPEG, and WebP up to 5 MB and defines 200px and 600px variants. The Active Storage tables hold blobs, attachments, and tracked variants.

## 4. Routes

| Area | Verb | Path | Controller and action |
|---|---|---|---|
| Storefront menu | GET | `/` | `menu#index` (params `category`, `q`, `sort`, `page`) |
| Storefront item | GET | `/items/:id` | `items#show` (`:id` is `id-name-slug`) |
| Cart | GET | `/cart` | `carts#show` |
| Cart lines | POST | `/cart_items` | `cart_items#create` (`cart_item[item_id]`, optional `cart_item[quantity]`) |
| Cart lines | PATCH, PUT, DELETE | `/cart_items/:id` | `cart_items#update`, `destroy` (Turbo Stream, HTML fallback) |
| Checkout | GET | `/checkout/new` | `checkouts#new` (login required) |
| Checkout | POST | `/checkout` | `checkouts#create` (`order[...]` with `Order::CHECKOUT_FIELDS`) |
| Orders | GET | `/orders` | `orders#index` (login required, own orders, 10 per page, param `page`) |
| Order | GET | `/orders/:id` | `orders#show` (login required, own orders only) |
| Order cancellation | POST | `/orders/:order_id/cancellation` | `orders/cancellations#create` (login required, own orders only through `current_user.orders`, `OrderPolicy#cancel?`) |
| Admin dashboard | GET | `/admin` | `admin/dashboard#show` (param `range`: `today` default, `7_days`, `30_days`; anything else shows today) |
| Admin orders | GET | `/admin/orders` | `admin/orders#index` (params `status`, `q` max 60 chars, `page`; 20 per page) |
| Admin order | GET | `/admin/orders/:id` | `admin/orders#show` (optional `status`, `q`, `page` for the back link) |
| Admin order status | PATCH, PUT | `/admin/orders/:order_id/status` | `admin/orders/statuses#update` (param `status`; `OrderPolicy#update_status?`; Turbo Stream `admin/orders/statuses/update.turbo_stream.erb`, HTML fallback redirects back) |
| Admin categories | GET, POST | `/admin/categories` | `admin/categories#index`, `create` |
| Admin categories | GET | `/admin/categories/new`, `/admin/categories/:id/edit` | `admin/categories#new`, `edit` |
| Admin categories | PATCH, PUT, DELETE | `/admin/categories/:id` | `admin/categories#update`, `destroy` |
| Admin items | GET, POST | `/admin/items` | `admin/items#index`, `create` |
| Admin items | GET | `/admin/items/new`, `/admin/items/:id/edit` | `admin/items#new`, `edit` |
| Admin items | PATCH, PUT | `/admin/items/:id` | `admin/items#update` |
| Admin item retirement | POST, DELETE | `/admin/items/:item_id/retirement` | `admin/items/retirements#create` (retire, `ItemPolicy#retire?`), `#destroy` (restore, `ItemPolicy#restore?`) |
| Registration | GET | `/users/sign_up` | `users/registrations#new` |
| Registration | POST | `/users` | `users/registrations#create` |
| Registration | GET | `/users/edit` | `users/registrations#edit` |
| Registration | PATCH, PUT | `/users` | `users/registrations#update` |
| Sessions | GET, POST | `/users/sign_in` | `devise/sessions#new`, `devise/sessions#create` |
| Sessions | DELETE | `/users/sign_out` | `devise/sessions#destroy` |
| Password reset | GET | `/users/password/new` | `devise/passwords#new` |
| Password reset | POST | `/users/password` | `devise/passwords#create` |
| Password reset | GET | `/users/password/edit` | `devise/passwords#edit` |
| Email confirmation | GET | `/users/confirmation/new` | `users/confirmations#new` (resend form) |
| Email confirmation | POST | `/users/confirmation` | `users/confirmations#create` (`user[email]`, optional `return_to`: only `/cart` or `/users/edit`) |
| Email confirmation | GET | `/users/confirmation?confirmation_token=` | `users/confirmations#show` (the emailed link) |
| Password reset | PATCH, PUT | `/users/password` | `devise/passwords#update` |
| Account unlock | GET | `/users/unlock/new` | `devise/unlocks#new` (ask for a new unlock link) |
| Account unlock | POST | `/users/unlock` | `devise/unlocks#create` (`user[email]`; same answer for every email) |
| Account unlock | GET | `/users/unlock?unlock_token=` | `devise/unlocks#show` (the emailed link) |
| Health | GET | `/up` | `rails/health#show` |

The menu, item and cart pages are public and need no login or Pundit check. Cart lines are always loaded through `current_cart`, so another person's line gives a 404. Checkout and order pages need login (Devise `authenticate_user!`); orders are loaded through `current_user.orders`, so another user's order gives a 404 (also for admins on these customer pages); `OrdersController` also authorizes every action with `OrderPolicy` and uses `verify_authorized`. Registration routes are defined explicitly so the account-deletion routes are not available. `/admin` is the admin namespace root; its base controller requires sign-in and authorizes `AdminPolicy`. Items have no show or destroy route. There are no custom member or collection routes: actions beyond the standard seven are singular nested resources with their own controllers (`Admin::Items::RetirementsController`, `Admin::Orders::StatusesController`, `Orders::CancellationsController`). The admin ones inherit `Admin::BaseController`; the customer one checks login, loads through `current_user.orders` and uses `verify_authorized`. The `Orders` and `Admin::Orders` controller namespaces share their name with the `Orders::` services; Zeitwerk allows a namespace across folders, and `Admin::Orders::StatusesController` calls `::Orders::ChangeStatus` with a leading `::`. Rails also exposes its generated Active Storage routes (Action Mailbox, Action Text and Action Cable are not loaded since 2026-12-17).

## 5. Services and concerns

| Name | What it does |
|---|---|
| `Carts::MergeGuestCart.call(user:, token:)` | Locks the guest cart, adds its purchasable lines to the user's cart (quantities summed and capped), deletes the guest cart, all in one transaction. Returns a result with `success?`, `cart`, `errors` |
| `Orders::PlaceOrder.call(user:, cart:, params:)` | Refuses a user whose email is not confirmed (`UNCONFIRMED_EMAIL`, nothing saved, no email). Then, in one transaction: locks the cart row, reloads its lines, fails if the cart is empty or blocked, builds the order with item snapshots and server-computed totals (delivery fee from settings for delivery, 0 for pickup), saves it and clears the cart. It queues one `OrderMailer.confirmation` email through `Orders::SendEmail` inside `ActiveRecord.after_all_transactions_commit`, so only after every open transaction (including an outer one) has committed, and never on rollback. Uses only `Order::CHECKOUT_FIELDS` from params. Returns `success?`, `order` (nil when the cart was the problem, the invalid order on validation errors), `errors` |
| `Orders::ChangeStatus.call(order:, to:, actor:)` | The only place an order status changes. Locks the order row (`with_lock`), checks the status name, `Order#can_transition_to?` and the actor (admins: any allowed move; customers: only their own order from ordered to cancelled), then saves the status and its timestamp. It queues one `OrderMailer.status_changed(order, to, changed_by)` email inside `ActiveRecord.after_all_transactions_commit` (after every open transaction commits, never on rollback) (`changed_by` is `restaurant` for admins, `customer` otherwise). Returns `success?`, `order`, `error`; on failure nothing changes and no email is queued |
| `Orders::SendEmail.call(email, order, *arguments)` | Queues one `OrderMailer` email with `deliver_later`. Any error is logged with the order id (no personal data) and it returns false, so email never breaks an order |
| `CurrentCart` (controller concern in `ApplicationController`) | `current_cart` helper (user cart, guest cart from `session[:cart_token]`, or an unsaved cart); `before_action` that runs the merge when a signed-in user still has a guest token |

Query objects (`app/queries`): `Dashboard::Stats.new(range:, now: Time.current)` gives every dashboard number, each one memoized query (10 for the page). Orders that came in (placed in the range, not cancelled): `orders_count`, `fulfillment_counts`, and the daily orders column; `status_counts` (placed, cancelled included). Money (status completed, `completed_at` in the range): `completed_orders_count`, `sales_cents`, `average_order_cents` (BigDecimal rounding, 0 with none), `top_items` (5, by quantity, then name) and the daily sales column. `days` uses two `GROUP BY` local-date queries with zeros filled; `waiting_orders_count` and `recent_orders` (10) ignore the range. `period` is local midnight of the first day to the end of today.

Jobs (`app/jobs`): `PurgeStaleCartsJob` deletes guest carts not updated for `guest_cart_expiry_days` (`Cart.purge_stale_guest_carts`, `in_batches.delete_all`: one SELECT and one DELETE per 1,000 carts, lines removed by the cascade) and logs the count. Solid Queue runs it every night at 4am Karachi time in production (`config/recurring.yml`, `purge_stale_guest_carts`, cron `0 4 * * * Asia/Karachi`); this needs the Solid Queue worker (`bin/jobs` or `SOLID_QUEUE_IN_PUMA`). Development has no scheduler. Rake task: `ruby bin/rails carts:purge_stale` runs the same job right away.

## 6. Policies and roles

`User` has `customer` and `admin` roles. New registrations always use the customer default, and role is not permitted from request parameters. `ApplicationPolicy` denies standard actions by default, has a private `admin?` (`user&.admin? || false`) and a class macro `allow_admin(*actions)` that defines each named action as `admin?` with `define_method`. `AdminPolicy#access?` permits only admins; `CategoryPolicy` (`allow_admin :index?, :new?, :create?, :edit?, :update?, :destroy?`) and `ItemPolicy` (the same plus `:retire?, :restore?`, without `:destroy?`) permit admin CRUD and item retire/restore actions. The admin base controller authorizes every admin action and verifies that authorization ran. `OrderPolicy`: `index?` any signed-in user; `show?` owner or admin; `cancel?` owner while ordered, or admin when the transition is allowed; `update_status?` admins only (the transition itself is checked by `Orders::ChangeStatus`); `Scope` gives customers their orders, admins all, guests none (`Admin::OrdersController` loads every order through it). Checkout also needs a confirmed email: `CheckoutsController#redirect_unless_email_confirmed` and `Orders::PlaceOrder` both check `confirmed?`. Unconfirmed users can log in, browse and use the cart (`allow_unconfirmed_access_for = nil`). Customer order pages still load through `current_user.orders`. Pundit errors redirect guests to sign-in and signed-in users to the previous page or storefront (the storefront when the previous page is a `/users` login or sign up form, so Devise's "already signed in" never hides the alert). Missing records render the custom 404 page.

**Login protection (feature 15).** Rack::Attack (`config/initializers/rack_attack.rb`) runs after the session and `RemoteIp` middleware and before the router. Throttles, counted in `Rails.cache` (Solid Cache in production, memory in development, null in tests): `logins/ip` 5 per 20 s and `logins/email` 5 per minute on `POST /users/sign_in`; `emails/ip` 5 per hour and `emails/email` 3 per hour per address on `POST /users`, `/users/password`, `/users/confirmation`, `/users/unlock`; `requests/ip` 300 per 5 minutes on everything except `/up` and `/assets/`. Over a limit: 429 with `Retry-After`, as a toast Turbo Stream (`shared/_too_many_requests`) when the request accepts Turbo Streams, else `public/429.html`. Devise `lockable` (`devise.rb`): 5 failed logins lock the account; `unlock_strategy :both` (email link or 1 hour); paranoid mode keeps one failure message. Devise `timeoutable`: 30 idle minutes, skipped while a remember-me cookie is valid; `remember_for` 2 weeks, `extend_remember_period` false.

**Other hardening (2026-12-17).** Logs filter checkout's `customer_name`, `phone`, `address_line1/2`, `city`, `postal_code`, `notes` and the sign-up `user.name` (`filter_parameter_logging.rb`; the same list hides them in `inspect`). Production allows only the `APP_HOST` Host header (`config.hosts`), with `/up` excluded for kamal-proxy; anything else gets 403. `config/application.rb` does not load Action Mailbox, Action Text or Action Cable. Item images are refused above 6000 pixels per side, read from the file header only, so a pixel bomb cannot tie up libvips. A Content Security Policy (`content_security_policy.rb`) is **enforced** (header `Content-Security-Policy`): everything from `'self'`, scripts and styles also by a per-response nonce, `img-src` adds `blob:`, `object-src 'none'`, `frame-ancestors 'none'`. Views must not use inline `style` attributes or inline scripts (a spec checks the views); the 429 page sends its own small policy.

## 7. Stimulus controllers

| Controller | Behavior |
|---|---|
| `dropdown_controller.js` | Opens and closes the mobile navigation menu; closes it on Escape (returning focus to its button) or an outside click |
| `flash_controller.js` | Dismisses notices after five seconds and lets the user close any message |
| `image_preview_controller.js` | Previews an item image selected in the admin form and revokes its temporary object URL |
| `search_controller.js` | Submits a filter form into its Turbo Frame (menu `menu_results`, admin orders `orders_results`), after a 300ms pause when typing or at once for chips and sort |
| `quantity_controller.js` | Cart line stepper: minus and plus keep the value between min and max, and the form submits after a 400ms pause |
| `fulfillment_toggle_controller.js` | Checkout: hides and disables the address fieldset for pickup and swaps the fee and total in the summary using server-formatted values |
| `confirm_dialog_controller.js` | Registers itself as Turbo's confirm method (`Turbo.config.forms.confirm`), so every `data-turbo-confirm` opens the styled `shared/_confirm_dialog` instead of the browser alert; resolves true only on the confirm button; reads the button label from `data-confirm-button` |
| `character_counter_controller.js` | Shows "N / max" for a text field with a `maxlength` (checkout notes) |

The dropdown controller is reused for the mobile nav, the signed-in account menu and the admin sidebar. Admin item lists use Pagy at 20 records per page and the storefront menu uses Pagy at 12 per page; both render `shared/_pagination`, which keeps filters in its links. `config/initializers/pagy.rb` sets `raise_range_error`, so a page number past the last page raises `Pagy::RangeError`; `ApplicationController#redirect_to_last_page` catches it for every list (menu, My orders, admin items, admin orders) and redirects (303) to the last page with the other query params kept. The URL is built from `request.path` plus `to_query`, not `url_for`, so a `host` key in the query cannot redirect off the site.

**UI system** (details in `docs/ui-guidelines.md`): theme tokens and component classes (`btn`, `field`, `card`, `badge`, `chip`, `table`, `page-title`...) live in `app/assets/tailwind/application.css`. `UiHelper` provides `format_price`, `format_fee` ("Free" for 0), `icon` (inline SVG from `ICON_PATHS`), `brand_mark`, `status_badge`, `item_status_badge` and `order_status_badge` (`ORDER_STATUS_TONES`: ordered warning, preparing primary, completed success, cancelled neutral); `OrdersHelper#order_timeline_steps` (Ordered, Preparing, Completed or Cancelled with time and state done/current/upcoming) and `#cancel_blocked_reason`; `CheckoutsHelper#checkout_amounts` gives the formatted fee and total per fulfillment choice; `OrdersHelper#order_address` (address lines joined with `<br>`) and `#order_address_lines` (the plain lines, also used by the text emails); `Admin::OrdersHelper` (`order_status_action_label`, `quick_action_status` = next non-cancel status, `admin_orders_empty_message`, `order_list_filters` = `status`/`q`/`page` from the query string); `Admin::DashboardHelper` (`dashboard_range_label`, `dashboard_range_phrase`, `dashboard_period_text` with the real dates, `dashboard_range_link` with `aria-current`, `dashboard_status_badge`, `dashboard_bar_percent`); admin dashboard views in `app/views/admin/dashboard/` (`show`, `_stat` for one number block, a link when given a path); `AdminHelper#admin_nav_link` builds sidebar links and `AdminHelper#price_field_value` shows the item price field with two decimals. Shared partials: `_header`, `_footer`, `_flash` (floating toasts), `_page_header`, `_empty_state`, `_pagination`, `_error_summary`, `_model_field_errors`, `_confirm_dialog` (native `<dialog>` used for every `data-turbo-confirm`, rendered once in each layout), and `_auth_card` (a partial layout for the Devise pages). The admin layout drops `max-w-6xl` on `main` when a page sets `content_for :full_width` (used by the admin orders list). The storefront layout has a `:banner` slot inside `main` for full-width bands (used by the menu). Item cards (`items/_card`) are shared by the menu and the item page; their "Add" button posts to `/cart_items` and is disabled for sold out items. Cart partials live in `app/views/carts/` (`_contents`, `_line`, `_summary`, `_header_link` with id `cart_link`, `_mobile_bar` with id `cart_mobile_bar`); Turbo Streams in `app/views/cart_items/` target those ids and append `shared/_toast` to `#flash_messages`. Pages that show their own summary (cart, checkout) set `content_for :hide_mobile_cart_bar` so the layout skips the mobile bar. Checkout views live in `app/views/checkouts/` (`new`, `_summary` as a `<details>` that collapses on mobile, `_field` for a labelled field with hint and errors); `orders/_totals` renders the subtotal, fee and total rows for both checkout and the order page. Order views: `orders/index` (history, Pagy 10 per page, empty state), `_row`, `_timeline` (customer status card: `_status_steps` with `aria-current="step"`, plus the cancel button or the reason it is not possible), `_status_steps` (shared with admin); admin order views in `app/views/admin/orders/` (`index` with search and status chips in one GET form and a `orders_results` frame with `target="_top"`, `show`, `_row`, and the Turbo Stream targets `_list_status`, `_quick_action`, `_status_badge`, `_status_card`, ids `list_status_order_N`, `quick_action_order_N`, `status_badge_order_N`, `status_card_order_N`, tab counts `status_count_<status|all>`); `.chip` is `relative` so its `sr-only` radio stays inside scrolling chip rows; the account menu has a "My orders" link. Page titles: a page sets only its own part with `content_for :title`; `layouts/application` adds "| Dinner Dash" and `layouts/admin` adds "| Admin | Dinner Dash". `public/400`, `404`, `406-unsupported-browser`, `422`, `429` and `500` share one branded template. `shared/_flash` shows only text values (Devise's `timedout: true` marker is skipped). The menu's `menu_results` frame has `target="_top"` like `orders_results`, so forms inside it act on the whole page. `db/seeds.rb` loads `db/seeds/users.rb` (admin; sample customer in development), `menu.rb` and `orders.rb` (development only: 7 back-dated demo orders in every status for the sample customer, added only while that customer has no orders). `db/seeds/menu.rb` creates eight categories (Breakfast, Starters, Mains, Pizza, Pasta, Sides, Desserts, Drinks) and 34 items idempotently; matching local JPG files in `db/seeds/images/` (one per item, all 34 included) are attached when present.

## 8. Mailers

Devise (`Devise::Mailer`, parent `ApplicationMailer`) sends the password-reset and confirmation emails (`devise/mailer/confirmation_instructions`, HTML and text; subject "Confirm your Dinner Dash email"; says "new email address" when it goes to `unconfirmed_email`). `User#send_devise_notification` queues them with `deliver_later`. Links last 3 days (`confirm_within`); `User#resend_confirmation_instructions` makes every resend a fresh link. Since feature 15 Devise also sends the unlock email (`devise/mailer/unlock_instructions`, HTML and text, subject "Unlock your Dinner Dash account") when the 5th wrong password locks an account.

`ApplicationMailer` sets `mailer_from` as the default sender, uses `layouts/mailer` (HTML: paper background, single 600px white card, restaurant name, footer; text: name, body, footer) and adds `MailerHelper#email_style(name)`, the inline styles built from the palette tokens. Devise's password-reset email uses the same layout.

`OrderMailer` (helpers `UiHelper`, `OrdersHelper`, `OrderMailerHelper`):

| Method | Sent by | Subject |
|---|---|---|
| `confirmation(order)` | `Orders::PlaceOrder` after commit | `Your order {number} is placed` |
| `status_changed(order, status, changed_by)` | `Orders::ChangeStatus` after commit (preparing, completed, cancelled; customer cancel included) | `Order {number}: being prepared / completed / cancelled` |

Both go to `order.user.email`, have HTML and text parts, and render `order_mailer/_details` (fulfillment address or pickup note, items, subtotal, fee, total, `order_url` link). The cancelled email says "You cancelled this order." or "The restaurant cancelled this order." Emails are queued with `deliver_later` (Active Job stores the order's GlobalID; the job reloads it). Previews: `spec/mailers/previews/order_mailer_preview.rb`, at `/rails/mailers` in development.

| Environment | Delivery | Link host | Jobs |
|---|---|---|---|
| development | Letter Opener; `:smtp` when `SMTP_USERNAME` is set (then delivery errors are raised into the log) | `localhost:3000` | async (in the server process) |
| test | `:test` (`ActionMailer::Base.deliveries`) | `example.com` | `:test` adapter (only recorded) |
| production | `:smtp` | `APP_HOST`, protocol `APP_PROTOCOL` (default `https`) | Solid Queue: run `bin/jobs`, or set `SOLID_QUEUE_IN_PUMA` |

SMTP settings live once in `config/application.rb` and read `SMTP_ADDRESS` (default `smtp.gmail.com`), `SMTP_PORT` (default 587), `SMTP_USERNAME`, `SMTP_PASSWORD`, with STARTTLS. Some networks block outgoing mail ports (25, 465, 587): the job then fails with `Net::OpenTimeout` in the log and the order is unaffected. The developer's home Wi-Fi does this; delivery works over a mobile hotspot. AWS EC2 blocks only port 25.

## 9. Settings (`config/initializers/dinner_dash.rb`)

| Setting | Default | Used for |
|---|---|---|
| `restaurant_name` | `Dinner Dash` | Page title, header, home page, and footer |
| `currency_symbol` | `$` | `UiHelper#format_price` |
| `delivery_fee_cents` | `300` | `Order.delivery_fee_cents_for(:delivery)`, checkout totals |
| `max_quantity_per_line` | `20` | `CartItem::MAX_QUANTITY`, quantity validation and steppers |
| `max_cart_lines` | `30` | `Cart::MAX_LINES`, lines allowed per cart |
| `guest_cart_expiry_days` | `30` | `carts:purge_stale` deletes guest carts older than this |
| `mailer_from` | `ENV["MAILER_FROM"]`, else `orders@dinnerdash.example` | Default `ApplicationMailer` and Devise sender |

## 10. Environment variables and credentials

In development these can live in the git-ignored `.env` file (template: `.env.example`, which is committed), loaded by dotenv. Empty values count as not set. Production sets them on the server.

| Name | Use | Safe example |
|---|---|---|
| `DATABASE_URL` | Optional Rails database connection override | `postgresql://<role>:<password>@localhost:5432/dinner_dash_development` |
| `PGUSER`, `PGPASSWORD` | Local PostgreSQL connection settings read by libpq | `PGUSER` is a Windows user variable; the password is in `%APPDATA%\postgresql\pgpass.conf` outside the repo; never commit values |
| `PGHOST`, `PGPORT` | Optional local PostgreSQL host and port | `127.0.0.1`, `5432` |
| `DINNER_DASH_DATABASE_PASSWORD` | Production database password from generated `database.yml` | Supply through the deployment environment |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | Required seed values outside development | Set securely in the deployment environment |
| `RAILS_MASTER_KEY` | Decrypts `config/credentials.yml.enc` where `config/master.key` is not present (production). The key file is git ignored | Set in the deployment environment; never commit it |
| `RAILS_MAX_THREADS` | Sets the PostgreSQL connection pool size; defaults to `5` | `5` |
| `CI` | Enables eager loading in the test environment when present | Set by the CI runner |
| `APP_HOST` | Production host used in email links and the only Host header production accepts (`config.hosts`; required on a real server; falls back to `example.com` only so tasks can boot, which then refuses every real request) | `dinnerdash.com` or the EC2 public address |
| `APP_PROTOCOL` | Protocol of production email links; defaults to `https` | `http` until the server has SSL |
| `SMTP_USERNAME`, `SMTP_PASSWORD` | SMTP login. For Gmail: the Gmail address and a 16-character App Password. In development, setting `SMTP_USERNAME` switches from Letter Opener to real email | Set in the shell or server environment; never commit |
| `SMTP_ADDRESS`, `SMTP_PORT` | SMTP server; default `smtp.gmail.com`, `587` | Only for another provider |
| `MAILER_FROM` | Sender of all emails; Gmail only sends from its own account | `Dinner Dash <your.address@gmail.com>` |
| `PORT` | Port used by the generated `bin/dev`; defaults to `3000` | `3000` |

## 11. Decisions log

Newest at the bottom. Format: date, feature, decision, reason, alternatives rejected.

| Date | Feature | Decision | Reason |
|---|---|---|---|
| (start) | 00 | Single restaurant, one menu | Keeps the model simple for the first version |
| (start) | 00 | Payments are not part of version 1 | Planned as future work, see requirement 13 |
| (start) | 00 | Guests can browse and fill a cart, must log in to check out | Classic Dinner Dash rule, keeps orders tied to a user |
| (start) | 00 | Money stored as integer cents | Avoids float rounding errors (columns are `bigint` since 2026-12-17) |
| (start) | 00 | Item belongs to exactly one category | Simpler than many to many, enough for a menu |
| (start) | 00 | Items are retired, never deleted | Old orders must keep working |
| 2026-12-07 | 01 | Use installed Ruby 4.0.10, Rails 8.1.4.1, and PostgreSQL 19.0 | Matches the developer machine and the project requirement |
| 2026-12-07 | 01 | Define the UI palette and font with Tailwind v4 `@theme` tokens | Uses the mechanism provided by the generated Tailwind setup |
| 2026-12-07 | 01 | Keep `tailwindcss:watch[always]` in the dev Procfile | Keeps the watcher alive when Foreman starts without an interactive stdin |
| 2026-12-07 | 01 | Invoke Rails through Ruby in the setup and dev process files | Avoids Windows `Exec format error` when spawning extensionless Rails scripts |
| 2026-12-07 | 02 | Use Devise's database authentication, registration, recovery, remember-me, and validation modules | Covers the required sign-in flows without adding confirmation, lockout, or social-login features |
| 2026-12-07 | 02 | Keep new registrations at the customer role and validate roles in both Rails and PostgreSQL | Prevents request parameters from granting admin access and rejects invalid stored roles |
| 2026-12-07 | 02 | Use Devise paranoid password recovery and the same response for known and unknown emails | Avoids revealing whether an account exists |
| 2026-12-07 | 02 | Omit registration cancel and destroy routes as well as the delete-account UI | Account deletion is outside the authentication requirement |
| 2026-12-08 | 03 | Protect the admin namespace in a shared base controller with a headless admin policy | Later admin pages inherit the same authentication and authorization checks |
| 2026-12-08 | 04 | Generate category slugs from names and enforce case-insensitive uniqueness in PostgreSQL | Prevents duplicate menu names and keeps category URLs stable and readable |
| 2026-12-08 | 04 | Store prices in cents and retire items instead of deleting them | Avoids float rounding and preserves menu records for future order history |
| 2026-12-08 | 04 | Use Active Storage with named variants and validate uploads on the model | Reuses the Rails attachment system and rejects unsupported or oversized images |
| 2026-12-08 | 05 | Put category chips (radio buttons), search and sort in one GET form that targets a Turbo Frame with `advance` | Filters always stay in sync and URLs stay shareable; separate chip links outside the frame would show a stale active chip |
| 2026-12-08 | 05 | Replace the placeholder `HomeController` with `MenuController` at the root | The requirement makes the menu the home page |
| 2026-12-08 | 04 | Commit 16 seed photos (Unsplash License, 1200x900, about 2.4 MB) in `db/seeds/images/` | Every clone and `db:reset` gets the same demo photos; uploads in `storage/` are git ignored. The seed itself never downloads |
| 2026-12-10 | 04 | Add 4 seed categories (Breakfast, Pizza, Pasta, Sides) and 18 items with 18 more Unsplash photos (sources in `SOURCES.md`) | A fuller demo menu for testing pagination, category filters and the dashboard; same rules as the first 16 photos |
| 2026-12-08 | UI | Redesign as a "bistro menu card": cream background, forest brand surfaces, tomato main action, system serif headings | The first UI was plain and repetitive. System fonts keep it fast with no extra requests; web fonts and UI libraries were rejected |
| 2026-12-08 | UI | Move repeated Tailwind class strings into `@layer components` classes and an `icon` helper | One vocabulary for every view, shorter templates, and future features look the same without copying classes |
| 2026-12-09 | 06 | Carts live in the database: one per user, or one per guest found by a random session token; nothing is saved until the first add | Survives page reloads and login, and page views never create rows. A cookie-only cart was rejected because it cannot be merged or checked on the server |
| 2026-12-09 | 06 | Access to cart lines is scoped through `current_cart` instead of a Pundit policy | The requirement asks for scoping; a policy would repeat the same check |
| 2026-12-09 | 06 | Turbo Stream replies update only the badge, line total, summary and toast | The quantity stepper keeps focus while the customer keeps clicking |
| 2026-12-09 | 06 | The checkout button is shown disabled to customers until feature 07 | Feature 07 builds checkout; feature 06 must not build ahead (replaced by a real link in 07) |
| 2026-12-09 | 07 | Place orders in one service transaction that locks the cart row and re-reads its lines | Prevents partial orders and duplicate orders from double submits; a client-side guard alone was rejected |
| 2026-12-09 | 07 | Order items snapshot name and price; totals are computed only on the server from `Order::CHECKOUT_FIELDS` input | Old orders never change with the menu, and tampered totals in params are ignored |
| 2026-12-09 | 07 | Random `DD-YYMMDD-XXXXX` order numbers backed by a unique index | Ids would reveal order volume; the index guards against a collision race |
| 2026-12-09 | 07 | Delivery is the default choice and admins may also check out | The requirement does not decide either; both are listed as assumptions in the 07 doc |
| 2026-12-09 | 04 | Retire and restore redirect back to the page they came from (`redirect_back_or_to`), falling back to `/admin/items` | The admin keeps their search, filters and page. Passing every filter as hidden fields was rejected as more code for the same result |
| 2026-12-09 | 07 | Set the app time zone to `Karachi` (the developer's and restaurant's zone) | Order times showed UTC, 5 hours behind. Times stay UTC in the database; display and the order number date use local time. Feature 11 (dashboard) relies on this zone |
| 2026-12-10 | 08 | Status rules are one `Order::STATUS_TRANSITIONS` table and every change goes through `Orders::ChangeStatus`, which locks the order row | One source of truth for customers and admins; the lock stops a cancel and an admin change from racing. Status changes in controllers were rejected |
| 2026-12-10 | 08 | Customer order pages load through `current_user.orders`; `OrderPolicy::Scope` (admins see all) is kept for the admin screens | Instructions rule 7 requires user scoping on customer pages; an admin's "My orders" showing every customer's orders would be confusing |
| 2026-12-10 | UI | Confirmations use one styled native `<dialog>` registered with `Turbo.config.forms.confirm` | The browser alert looked out of place. A native dialog gives focus trapping, Escape and screen-reader support for free; a custom div modal or a JS library was rejected |
| 2026-12-10 | 09 | Admin status changes reuse `Orders::ChangeStatus`; `OrderPolicy#update_status?` only checks the admin role | One place for transition rules; a bad move gets the service's clear message instead of a generic "not allowed" |
| 2026-12-10 | 09 | Admin status replies are one Turbo Stream that targets both the list and the order page by id | Turbo skips missing ids, so one template serves both pages; passing a "came from" param was rejected as extra code |
| 2026-12-10 | 09 | Tab counts cover all orders and the tabs sit in the search form outside the frame | Tabs and search stay in sync, like the menu chips. Search-dependent counts inside the frame would leave a stale hidden status in the form |
| 2026-12-10 | 09 | Item counts on the admin list come from one grouped `SUM(quantity)` per page | The requirement asks for no per-row query; preloading every line was rejected as loading more than needed |
| 2026-12-10 | 09 | The admin orders list opts out of the `max-w-6xl` content width with `content_for :full_width`, and shows the placed time under the order number | The table was cut off at 1280px and left empty bands on wide screens. Making every admin page full width was rejected because forms become hard to read when stretched |
| 2026-12-10 | 11 | Dashboard numbers live in the query object `Dashboard::Stats`, one memoized query per number | The page costs 8 queries whatever the data size; a service was rejected because nothing is written, and controller queries break the thin-controller rule |
| 2026-12-10 | 11 | Ranges are calendar days in `Time.zone`, and the daily table groups by the local date in PostgreSQL | An order at 00:01 local is still the previous day in UTC; grouping in Ruby or by UTC date would put it on the wrong row |
| 2026-12-10 | 11 | Pickup vs delivery, top items and the daily table leave out cancelled orders, like orders and sales; only the status breakdown includes them | The developer chose this when asked; the split then adds up to the orders number |
| 2026-12-10 | 11 | Daily bars are plain `div`s with a percent width, scaled to the best day by sales | The requirement says no chart library; numbers stay in the row for screen readers |
| 2026-12-10 | 11 | Sales and orders keep counting by the day an order was placed, not the day it was completed; the page states this and shows the real dates | The developer chose it when asked; it matches requirement 11, and an order's money never moves between days when its status changes later |
| 2026-12-10 | 11 | Sales, average, top items and daily sales count completed orders on the day they were completed (replaces the placed-date rule above); orders, status and pickup vs delivery stay on the placed date. `orders.completed_at` got an index | The developer wants sales to rise when an order is finished. Open orders are not money yet. Counting only completed orders by placed date was rejected because finishing an old order would change past days |
| 2026-12-10 | 03 | When access is denied right after logging in, go to the storefront instead of back to the login form | Going back showed Devise's "You are already signed in." and hid "You are not allowed to do that." Clearing the stored location on login was rejected because it would also drop the useful "return to where you were" for allowed pages |
| 2026-12-10 | 05 | Preload item images with `includes(image_attachment: :blob)` (`Item.with_image`), not `with_attached_image`, and drop the test Bullet safelist | `with_attached_image` also loads variant records that pages never read, so Bullet logged hints in development. A matching development safelist was rejected because it would hide the waste instead of removing it |
| 2026-12-10 | 12 | Upgrade `image_processing` to 2.3 and list `ruby-vips` in the Gemfile | bundler-audit reported a critical advisory in 1.14. It was not reachable here (fixed variants only), but the developer chose to upgrade; 2.x needs `ruby-vips` named explicitly |
| 2026-12-10 | 12 | Layouts build the `<title>` from the page part plus the app name | Storefront pages repeated the name, admin and Devise pages left it out. One place now decides the format |
| 2026-12-10 | 12 | Demo orders are written directly in `db/seeds/orders.rb`, back-dated, and only while the sample customer has none | `Orders::PlaceOrder` always stamps the current time, so it cannot make last week's orders for the dashboard. The guard keeps `db:seed` safe to repeat |
| 2026-12-10 | 12 | Back the delivery-address validation with a DB check constraint | Instructions ask for DB constraints for simple rules; the other order rules already had one |
| 2026-12-10 | 10 | Send order emails from `Orders::PlaceOrder` and `Orders::ChangeStatus` after commit, through `Orders::SendEmail`, which logs and swallows errors | The requirement forbids callbacks and says mail must never break an order. Model callbacks were rejected |
| 2026-12-10 | 10 | `status_changed` receives the status and who changed it | No column records who cancelled, and the email must describe its own change even if the order moves on before the job runs |
| 2026-12-10 | 10 | Real delivery through Gmail SMTP configured only by environment variables, no gem | Reaches any inbox (Gmail, Yahoo, Outlook); about 500 recipients a day is enough for this project. A transactional service or Amazon SES can replace it by changing the `SMTP_*` variables |
| 2026-12-10 | 10 | Keep the local SMTP login in a git-ignored `.env` file loaded by the dotenv gem (development only), with a committed `.env.example` | Chosen by the developer so the secrets persist without typing them in each terminal. Secrets in code were rejected (they would reach Git); Windows user variables and Rails credentials were the alternatives |
| 2026-12-10 | 06 | Schedule the guest-cart purge as a Solid Queue recurring task (`PurgeStaleCartsJob`), with the rake task calling the same job | Solid Queue is already the production job runner, so no cron or new gem is needed; the zone is written in the cron line because the server clock may be UTC. Windows Task Scheduler and system cron were rejected |
| 2026-12-11 | 14 | Devise `confirmable` with `allow_unconfirmed_access_for = nil`: confirmation is required to place an order, not to log in | Developer's option b. Sign up keeps signing in, so the guest cart merge and welcome flow did not change. Blocking login and a grace period were rejected |
| 2026-12-11 | 14 | Confirmation links last 3 days and every resend issues a new token | Devise's suggested period; a fresh token gives a full 3 days and kills the old link (Devise would resend the same one) |
| 2026-12-11 | 14 | Email changes are confirmed first (`reconfirmable`) and the migration marks existing users confirmed | A typo in a new email cannot take over orders and login; existing accounts keep working with no extra step |
| 2026-12-11 | 14 | Devise emails are queued with `deliver_later` (`User#send_devise_notification`) | Devise sends during the request by default; a blocked mail port would have broken sign up and password reset |
| 2026-12-17 | 04 | Items and categories are many to many through a `Categorization` join model (`has_many :through`), replacing `items.category_id` and the start rule "Item belongs to exactly one category" | The lead asked for it: one dish can sit in several categories without being created twice. `has_and_belongs_to_many` was rejected because it has no model, so the link could not be queried as a model, validated, or protected by `restrict_with_error`. A PostgreSQL array of ids was rejected because arrays cannot have foreign keys |
| 2026-12-17 | 04 | Item names are unique across the whole menu (index on `lower(name)`), every item needs at least one category, and a category holding items still cannot be deleted | An index covers one table, so the old per-category name index could not stay; one name per dish also keeps carts, orders and emails clear. Per-category uniqueness by validation alone was rejected (no database guarantee) |
| 2026-12-17 | 05 | An item is on the menu while at least one of its categories is active; scopes use subqueries on `categorizations`, not joins | A join returns an item once per active category, which would repeat cards and break Pagy's count. "All categories active" was rejected as too strict |
| 2026-12-17 | 04, 08, 09 | Replace the custom member routes `retire`, `restore`, `update_status` and `cancel` with singular nested resources: `retirement` (create/destroy), `status` (update) and `cancellation` (create), each with its own controller | The lead asked for RESTful routes only. Each controller keeps to the seven standard actions and does one job. `docs/instructions.md` section 7 changed with it. A separate `RestorationsController`, a `status_changes` create (no history is stored) and a shared `status` resource for customers were rejected; old URLs were removed, not redirected, because only the app's own buttons used them |
| 2026-12-17 | 15 | Throttle with the `rack-attack` gem: per IP for logins, email-sending requests and all requests, plus per email for logins | The lead asked for rate limiting. One middleware file covers Devise's controllers without subclassing them, and counters are shared through Solid Cache. Rails 8 `rate_limit` was rejected (one macro per controller, Devise controllers would need subclasses) |
| 2026-12-17 | 15 | Devise `lockable` after 5 failed logins with `unlock_strategy :both` (email link or 1 hour) | Stops password guessing on one account. Unlock by time means a stranger cannot lock an owner out for good; email only or time only were rejected |
| 2026-12-17 | 15 | Devise `timeoutable` at 30 minutes for everyone; remember me kept but capped at 2 weeks without extension | The lead asked that logins expire. Removing remember me was rejected (customers expect it); a shorter admin timeout was not requested |
| 2026-12-17 | 15 | A throttled Turbo form gets a toast Turbo Stream instead of the static 429 page | Turbo reloads the page when the response head lacks the app assets, which turned the 429 into an empty form with no message |
| 2026-12-17 | 07 | Unique index on `order_items (order_id, item_id)` plus an in-memory `Order` validation; the single `order_id` index was dropped | The lead asked for the cart's one-line-per-item rule at database level for orders too. A model `uniqueness` validation on `OrderItem` was rejected: lines of a new order are unsaved, so it cannot see a repeat in the same batch and costs a query per line |
| 2026-12-17 | 09 | CHECK constraints tie each order status to its time columns (two-way for completed and cancelled, `preparing_at` by status, times in order), repeated in the `OrderStatusTimes` concern | The lead asked for it: the dashboard's revenue relies on `status = completed AND completed_at`, and a bad write would have changed it silently. The lead's one-way checks were made two-way so a time cannot sit on the wrong status; transitions (which status may follow which) stay in Ruby because a CHECK sees only the new row, and a trigger was judged too heavy |
| 2026-12-17 | 06 | `cart_items → carts` foreign key with `on_delete: :cascade`; the stale cart purge uses `in_batches.delete_all` and `Cart` has no `dependent:` on its lines | The lead asked for it: destroying carts one by one cost a SELECT, a DELETE and a touch UPDATE per line. Cart lines are throwaway, so the database may delete them; order tables keep restricting foreign keys because order history must never vanish. Keeping `dependent: :destroy` next to the cascade was rejected (it would still load and delete each line in Rails) |
| 2026-12-17 | 04, 06, 07 | Every model length or maximum is also a CHECK constraint; columns without a model limit stay unlimited | The lead found the mix (only `users.name` checked) left unclear which limits were guaranteed. "Everywhere" matches the project rule to put simple rules in the database. CHECK with `char_length` was chosen over `varchar(n)`, which cannot hold a minimum and differs from `users_name_length`. Cost accepted: a limit change needs a migration as well |
| 2026-12-17 | 04 | The item name index is partial and leaves retired items out; the validation matches it; a clashing restore is refused with an alert | Items are never deleted, so a full index kept a retired name taken forever. Scope stays menu-wide (the lead's note described the older per-category index). The enum value 2 is written in the index condition because SQL does not know Rails enums; a spec ties it to `Item.statuses[:retired]` |
| 2026-12-17 | 04, 07 | All six money columns are `bigint`, not `integer` | A 4-byte integer caps an amount at $21,474,836.47. Today's limits (price $10,000, 20 per line, 30 lines) keep an order near $6,000,003, but `max_cart_lines` is only a model setting, so raising a limit could have made checkout fail with a range error. `bigint` costs 4 bytes per row. A check capping the order total was rejected: it keeps the hidden coupling and only changes the error |
| 2026-12-17 | 15 | Security review fix A: per-address email throttle, personal fields filtered from logs, production host allowlist, Action Mailbox/Text/Cable not loaded | Per-IP limits alone let many machines flood one inbox. Logs should not hold customer addresses. A forged Host header could steer absolute URLs. Unused frameworks only add public routes (`/rails/action_mailbox/...`, `/cable`); `solid_cable` went with Action Cable. The host list reads `APP_HOST` so the domain lives in one place, and its fallback refuses requests instead of allowing all |
| 2026-12-17 | 11, 15 | Content Security Policy in report-only mode with a random per-response nonce; the dashboard bar is an SVG width | A second defence if XSS ever slips past escaping. Report-only first, as the lead asked, so a missed source logs instead of breaking a page; enforcing is one line later. A random nonce is stronger than reusing the session id, and Turbo ignores nonces when it compares head scripts. The SVG `rect` width replaced an inline `style`, which needs no JavaScript, unlike a Stimulus controller. `'unsafe-inline'` for styles was rejected: it would also allow injected styles |
| 2026-12-17 | 15 | The Content Security Policy is enforced right away, not after a report-only period | The developer chose it. Report-only protects nothing, and with no report endpoint a waiting period only helps if someone watches the console. A browser check of every page type with blocking on showed no violations, and an injected script and style were blocked. `report_only = true` stays available for trying policy changes |
| 2026-12-17 | 04 | Item images are at most 6000 pixels wide and tall, checked from the file header at validation time | A tiny file can claim a huge size and tie up libvips when thumbnails are made. 6000 (the developer's choice) keeps 12 and 24 MP phone photos; the lead's 4000 would refuse most of them. `blob.metadata` is filled after the save by a background job, so it cannot validate; libvips' header read decodes no pixels. Files are read by path in binary mode because Windows text mode cuts them |
