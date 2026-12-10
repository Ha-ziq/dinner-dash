# 12: Polish and hardening

Status: done | Date: 2026-12-10 | Branch: set by developer

## 1. What was done

A full audit of the app: UI at 360/768/1280px, accessibility, security, performance, tests, code quality and seeds. Every finding is fixed below. No new features. `db:reset` now gives demo orders in every status, and `docs/PROJECT_WALKTHROUGH.md` explains the app for the presentation.

## 2. How it works

1. Pages set only their own title (`content_for :title, "Menu"`); `layouts/application` adds "| Dinner Dash" and `layouts/admin` adds "| Admin | Dinner Dash" with `safe_join`, which keeps the escaping.
2. `params.expect(category: [...])` (admin controllers) answers 400 when `category` is missing or not a hash. `require.permit` crashed with a 500.
3. `db/seeds.rb` loads `seeds/users.rb`, `seeds/menu.rb`, `seeds/orders.rb`. `orders.rb` builds 7 back-dated orders for the sample customer, only when that customer has none (safe to run again).
4. PostgreSQL check `orders_delivery_address_present` refuses a delivery order without `address_line1` and `city`, even if Rails validation is skipped.
5. `dropdown_controller#close` moves focus back to the toggle button when Escape closed a menu that held focus.

## 3. Files and database

- Created: `db/seeds/users.rb` (moved from `seeds.rb`), `db/seeds/orders.rb` (demo orders), `db/migrate/20261210120000_add_delivery_address_check_to_orders.rb`, `docs/PROJECT_WALKTHROUGH.md`, this doc.
- Changed: `Gemfile`/`Gemfile.lock` (see gems), `.gitignore` (`/config/*.key`), `config/routes.rb` (commented PWA routes removed), `config/locales/en.yml` ("Address line 1/2"; generated "hello" removed), `config/locales/devise.en.yml` (reset email subject).
- Changed: `admin/categories_controller.rb`, `admin/items_controller.rb` (`params.expect`, dead branch), `ui_helper.rb` (`format_fee`), `checkouts_helper.rb`. Views: both layouts (titles, `application-name` from settings, sidebar label contrast), every page's title, `menu/index` (chip overflow, 05), `carts/_line` and `_contents` (360px overflow, 06), `admin/items/index` (768px overflow) and `_form` (no empty `src`), `admin/orders/_status_card` (cancel text, 09), both order `show` pages (`format_fee`).
- Changed: `dropdown_controller.js`, `application.css` (placeholder `text-muted`), `public/400.html` and `406-unsupported-browser.html` (branded template). Deleted: `app/views/pwa/`.
- Database: check constraint `orders_delivery_address_present` on `orders`. Gems: `image_processing` 1.14 to 2.3.1 (critical advisory), `ruby-vips` added (2.x no longer installs it; developer approved). `jbuilder` and `mini_magick` removed (unused).

## 4. Rules and edge cases

| Route | Who | Enforced by |
|---|---|---|
| `/`, `/items/:id`, `/cart`, `/cart_items` | Anyone | Public; cart lines only through `current_cart` (another cart's line is a 404) |
| `/checkout`, `/orders`, `/orders/:id`, `cancel` | Signed-in user | `authenticate_user!`, `current_user.orders.find`, `OrderPolicy` + `verify_authorized` |
| `/users/*` | Devise | Devise; sign-up and account params allow only `name` extra; no role param |
| `/admin/**` | Admin | `Admin::BaseController`: login, `AdminPolicy#access?`, `verify_authorized`; model policies per action |

- Strong params everywhere: `params.expect`; checkout uses only `Order::CHECKOUT_FIELDS`; totals, status and role are never read from params.
- Secrets: no keys or passwords in code. Only the public development seed password is in the repo. ENV variables are listed in `architecture.md` and the README.
- Contrast: sidebar "Manage" label (4.0:1) and placeholders (3.8:1) now pass 4.5:1; all other pairs passed. Bullet: no N+1 on any guest, customer or admin page in development or tests. Indexes cover every `where`, `order` and join; no new index needed.

## 5. Decisions and assumptions

- Demo orders are built directly in the seed (back-dated, with real snapshots and totals), not through `Orders::PlaceOrder`, which always stamps "now".
- `config/master.key` was not git ignored. It is now; whether it was ever committed must be checked by the developer.
- Not changed: order emails (feature 10 is still skipped), and the harmless `mobile-web-app-capable` meta tags.

## 6. Tests

New or changed: `spec/system/checkout_spec.rb` (guest signs up from the cart and orders), `spec/seeds_spec.rb` (demo orders once, every status), `spec/models/order_spec.rb` (DB address check, error names), `spec/requests/admin/{categories,items}_spec.rb` (400 on bad params), title checks in `users/sessions_spec.rb`, `admin/dashboard_spec.rb`, `admin/orders_spec.rb`, `spec/helpers/ui_helper_spec.rb` (`format_fee`), `users/passwords_spec.rb` (subject).
`bundle exec rspec`: 450 examples, 0 failures. RuboCop: no offenses. Brakeman: 0 warnings. bundler-audit: no vulnerabilities.

## 7. Try it

1. `ruby bin/rails db:reset` (wipes your dev data), then log in as `customer@dinnerdash.test`: My orders shows 7 orders.
2. Log in as `admin@dinnerdash.test`: the dashboard's 7-day range shows sales and top items.
3. At 360px the menu chips scroll in their row and a cart line fits. In the account menu, Escape returns focus to its button.

## 8. Say it to my lead

Feature 12 was an audit, not new features. I checked every page at three widths, with the keyboard and with Bullet on, and fixed what broke: two pages that scrolled sideways on phones, low contrast text, wrong copy and a gem with a security advisory. Every route is protected by login, a Pundit policy or record scoping; the table in the doc shows which. `db:reset` now gives a full demo, and the walkthrough document explains the whole app.

## Later changes
