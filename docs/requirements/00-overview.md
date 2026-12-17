# 00: Product overview and global rules

Read this together with `docs/instructions.md` before starting any feature.

## 1. What we are building

Dinner Dash is an online ordering system for a single restaurant. Customers browse the menu, add items to a cart, create an account, place an order for delivery or pickup, and follow its status. Admins manage the menu and process orders.

This is an internship test project. The code quality, the structure, and the developer's ability to explain it matter as much as the features.

## 2. Roles

| Role | Can do |
|---|---|
| Guest (not logged in) | Browse the menu, search, view item details, fill a cart. Cannot check out. |
| Customer | Everything a guest can, plus check out, view own orders, cancel own order while status is "ordered", edit own account. |
| Admin | Everything in the admin area: manage categories, items, orders, see the dashboard. Admins can also use the storefront. |

Admins are created through `db/seeds.rb` or the Rails console. There is no admin sign up page. A user can never set their own role.

## 3. Decided stack

Ruby on Rails (installed version), PostgreSQL, Devise, Pundit, Hotwire (Turbo and Stimulus), Tailwind CSS, ERB views, Active Storage, Pagy, RSpec with FactoryBot, shoulda-matchers and Capybara, RuboCop, Brakeman, Bullet, letter_opener (development). No React, no JS frameworks.

## 4. Global business decisions

1. Single restaurant, single menu.
2. Guests can browse and keep a cart. They must log in or sign up to check out. When a guest logs in, the guest cart merges into the account cart.
3. Fulfillment is either delivery (address required, flat delivery fee) or pickup (no fee).
4. No payments in version 1. Orders are placed and handled without online payment. Payments are future work (requirement 13).
5. No taxes in version 1. Total = subtotal + delivery fee.
6. Each item belongs to one or more categories (many to many through `categorizations`). Changed on 2026-12-17 at the lead's request; it was "exactly one category".
7. Items are never deleted. They are "retired" so old orders keep working.
8. Money is stored as integer cents everywhere. Currency symbol and delivery fee come from `config/initializers/dinner_dash.rb`.
9. Order statuses: `ordered`, `preparing`, `completed`, `cancelled`.
10. A customer can cancel only while the order is `ordered`. An admin can cancel while `ordered` or `preparing`.
11. Order items store a snapshot of the item name and unit price at the time of ordering. Later menu changes never change old orders.

## 5. Data model overview

(Details are in each feature file. Fields below are the target design.)

```
users        id, name, email, encrypted_password, role (int enum), timestamps
categories   id, name, slug, description, position, active, timestamps
items        id, category_id, name, description, price_cents, status (int enum), timestamps
             + Active Storage image
carts        id, user_id (nullable, unique), token (nullable, unique), timestamps
cart_items   id, cart_id, item_id, quantity, timestamps
orders       id, user_id, order_number, status, fulfillment_type, customer_name, phone,
             address_line1, address_line2, city, postal_code, notes,
             subtotal_cents, delivery_fee_cents, total_cents,
             placed_at, preparing_at, completed_at, cancelled_at, timestamps
order_items  id, order_id, item_id, item_name, unit_price_cents, quantity, line_total_cents, timestamps
```

## 6. Build order

Build in this exact order. Each feature depends on the ones before it.

| # | File | Feature |
|---|---|---|
| 01 | `01-project-setup.md` | Rails app, gems, tooling, layout, settings |
| 02 | `02-authentication.md` | Sign up, log in, log out, password reset, account settings |
| 03 | `03-authorization-and-admin-area.md` | Roles, Pundit, admin layout, error pages |
| 04 | `04-categories-and-items-admin.md` | Admin CRUD for categories and items, images, retire |
| 05 | `05-storefront-menu.md` | Public menu, categories, search, item page |
| 06 | `06-cart.md` | Guest and user cart, merge on login |
| 07 | `07-checkout-and-order-placement.md` | Checkout form and placing orders |
| 08 | `08-customer-orders.md` | Order history, order page, cancel |
| 09 | `09-admin-order-management.md` | Admin order list, detail, status changes |
| 10 | `10-order-emails.md` | Confirmation and status emails |
| 11 | `11-admin-dashboard.md` | Admin dashboard numbers |
| 12 | `12-polish-and-hardening.md` | UI audit, accessibility, errors, seeds, README, walkthrough |
| 13 | `13-future-payments.md` | FUTURE. Do not build unless told. |

## 7. Non goals for version 1

Multiple restaurants, coupons, reviews and ratings, live order tracking, inventory counts, taxes, online payments, social login, email confirmation on sign up, admin user management, multi language, dark mode, native mobile app.

## 8. Conventions used in requirement files

- "Must" is required. "Should" is expected unless there is a good reason. "May" is optional.
- Each file has acceptance criteria as a checklist. A feature is done only when all are checked and the documentation step in `docs/instructions.md` is complete.
- If a requirement file and the code disagree, stop and ask.
- Every feature ends with the documentation step: write `docs/implementation/NN-name.md`, update `INDEX.md` and `architecture.md`, post the end-of-task report. This is automatic.
