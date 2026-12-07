# Architecture: Dinner Dash

This file describes the app as it is RIGHT NOW. The agent updates it after every feature (see `docs/instructions.md` section 2.3). If something here does not match the code, fix this file.

Last updated: (not started)
Features done: none

---

## 1. Environment

| Item | Value |
|---|---|
| Ruby | (fill in during feature 01) |
| Rails | (fill in during feature 01) |
| PostgreSQL | (fill in during feature 01) |
| Node needed? | (fill in during feature 01) |
| Time zone setting | UTC until the developer decides |

## 2. Gems in use (and why)

(Add a row per gem as it is added. Format: gem, group, reason, feature number.)

| Gem | Group | Why | Feature |
|---|---|---|---|

## 3. Data model

Planned tables (update to match `db/schema.rb` as they are built):

- `users`: name, email, encrypted_password, role (customer, admin)
- `categories`: name, slug, description, position, active
- `items`: category_id, name, description, price_cents, status (available, unavailable, retired), image (Active Storage)
- `carts`: user_id (nullable), token (nullable, guests)
- `cart_items`: cart_id, item_id, quantity
- `orders`: user_id, order_number, status, fulfillment_type, customer_name, phone, address fields, notes, money totals, status timestamps
- `order_items`: order_id, item_id, item_name, unit_price_cents, quantity, line_total_cents

Relationships:

- User has one cart and has many orders
- Category has many items
- Item belongs to a category, has many cart_items and order_items
- Cart has many cart_items
- Order has many order_items and belongs to a user

(Replace this section with the real, current schema summary once built.)

## 4. Routes

(List real routes grouped as storefront, customer, admin. Update every feature.)

## 5. Services

(List each service, what it does, who calls it.)

## 6. Policies and roles

(List each policy and the rules per role: guest, customer, admin.)

## 7. Stimulus controllers

(List each controller and the one behavior it provides.)

## 8. Mailers

(List each mailer method and when it is sent.)

## 9. Settings (`config/initializers/dinner_dash.rb`)

(List each setting, its default and where it is used.)

## 10. Environment variables and credentials

(List every ENV var or credential key the app reads, with a safe example. Never put real secrets here.)

## 11. Decisions log

Newest at the bottom. Format: date, feature, decision, reason, alternatives rejected.

| Date | Feature | Decision | Reason |
|---|---|---|---|
| (start) | 00 | Single restaurant, one menu | Keeps the model simple for the first version |
| (start) | 00 | Payments are not part of version 1 | Planned as future work, see requirement 13 |
| (start) | 00 | Guests can browse and fill a cart, must log in to check out | Classic Dinner Dash rule, keeps orders tied to a user |
| (start) | 00 | Money stored as integer cents | Avoids float rounding errors |
| (start) | 00 | Item belongs to exactly one category | Simpler than many to many, enough for a menu |
| (start) | 00 | Items are retired, never deleted | Old orders must keep working |
