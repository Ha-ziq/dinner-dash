# 04: Categories and items (admin)
Status: done | Date: 2026-12-08 | Branch: set by developer
Requirement: [04-categories-and-items-admin.md](../requirements/04-categories-and-items-admin.md)

## 1. What was done
Admins can create, edit, deactivate, and delete empty categories. Categories with items cannot be deleted.
Admins can create and edit menu items, upload/remove images, filter and paginate the list, and retire or restore items.
Prices are entered as decimals and stored as integer cents. Items are never deleted.

## 2. How it works
1. `config/routes.rb` sends `/admin/items` and `/admin/categories` requests to their admin controllers.
2. `Admin::BaseController` authenticates users and checks `AdminPolicy`; each action also authorizes its category or item policy.
3. The index actions load policy-scoped records. The item index filters search/category/status, preloads categories and images, then uses Pagy at 20 per page.
4. `form_with` submits permitted fields. Controllers save records and redirect with a notice, or render the form with status 422 and field errors.
5. Models validate names, prices, status, image type/size, and category deletion rules. Active Storage stores uploaded images and creates named thumbnail/card variants.
6. The shared admin layout renders the result. Stimulus previews a newly selected image in the form before upload.
New Rails concepts: virtual `price` converts decimal input to cents; Pundit policies authorize actions; Active Storage attaches and serves image files.

## 3. Files and database
- Created migrations: `db/migrate/20261208114853_create_active_storage_tables.active_storage.rb`, `db/migrate/20261208114910_create_categories.rb`, `db/migrate/20261208114911_create_items.rb`.
- Created models: `app/models/category.rb`, `app/models/item.rb`; policies: `app/policies/category_policy.rb`, `app/policies/item_policy.rb`.
- Created controllers: `app/controllers/admin/categories_controller.rb`, `app/controllers/admin/items_controller.rb`.
- Created category pages: `app/views/admin/categories/index.html.erb`, `app/views/admin/categories/new.html.erb`, `app/views/admin/categories/edit.html.erb`, `app/views/admin/categories/_form.html.erb`.
- Created item pages: `app/views/admin/items/index.html.erb`, `app/views/admin/items/new.html.erb`, `app/views/admin/items/edit.html.erb`, `app/views/admin/items/_form.html.erb`.
- Created shared/UI support: `app/views/shared/_model_field_errors.html.erb`, `app/javascript/controllers/image_preview_controller.js`, `config/initializers/pagy.rb`.
- Created menu seed: `db/seeds/menu.rb`; factories: `spec/factories/categories.rb`, `spec/factories/items.rb`; image test data: `spec/support/test_image.rb`.
- Created specs: `spec/models/category_spec.rb`, `spec/models/item_spec.rb`, `spec/policies/category_policy_spec.rb`, `spec/policies/item_policy_spec.rb`, `spec/requests/admin/categories_spec.rb`, `spec/requests/admin/items_spec.rb`, `spec/system/admin_menu_management_spec.rb`.
- Changed: `config/routes.rb`, `app/views/layouts/admin.html.erb`, `db/seeds.rb`, `db/schema.rb`, `README.md`, `config/environments/test.rb`, `docs/requirements/04-categories-and-items-admin.md`, `docs/implementation/INDEX.md`, and `docs/architecture.md`.
- Database: Active Storage blob, attachment, and variant tables; categories have unique case-insensitive names/slugs and nonnegative positions; items have a category FK, a case-insensitive per-category name index, positive cents, and a valid-status constraint.
- Gems added: None. Existing Active Storage, Pagy, Pundit, Stimulus, and Bullet are reused.

## 4. Rules and edge cases
- Guests go to sign-in; customers are denied admin actions by Pundit.
- Categories with any items are restricted from deletion; admins can deactivate them instead.
- Item status is available, unavailable, or retired. Restore sets status to available; no item destroy route exists.
- The item list defaults to non-retired items; search, category, status, and pagination filters compose.
- Invalid prices and images show field errors. Accepted images are PNG, JPEG, or WebP up to 5 MB.
- Developer confirms the front end, image transformation, and keyboard navigation work. On small screens, horizontal scrolling is confined to the table, as allowed by the UI guidelines.

## 5. Decisions and assumptions
- Category slugs follow the name; database indexes back case-insensitive uniqueness.
- Prices round to cents and are limited to $10,000.00; floats are not stored.
- Items are retired rather than deleted, preserving menu references for later order features.
- Seed images are optional local files; the seed never downloads images.

## 6. Tests
- Specs: model validation/scopes, admin policies, guest/customer/admin requests, filters, route restrictions, and the admin create-with-image/retire flow.
- `bundle exec rspec`: `80 examples, 0 failures` (developer run).
- `bundle exec rubocop`: `70 files inspected, no offenses detected`; `bundle exec brakeman -q`: `0 warnings`.

## 7. Try it
1. Run `ruby bin/rails db:seed` and start the app with `bin/dev`.
2. Sign in with the local admin account documented in the README and open `/admin/categories`.
3. Create a category, then create an item with a decimal price and PNG/JPEG/WebP image.
4. Search/filter items, edit one, retire it, switch the status filter to Retired, and restore it.
5. Check the visible focus ring while navigating by keyboard; tables scroll inside their own containers on small screens.

## 8. Say it to my lead
Categories organize the menu, and an item can be in several categories (since 2026-12-17, see Later changes). Admin routes use the shared admin guard and model policies. Prices are entered as decimals but stored as cents. Active Storage validates and stores images, while Stimulus previews a selected file. Items are retired instead of deleted, and the full RSpec suite currently passes.

## Later changes
2026-12-08: Added 16 seed photos in `db/seeds/images/` (Unsplash, sources in `SOURCES.md`). Downloaded once with the developer's approval; the seed still only attaches local files.
2026-12-08: UI redesign. Admin lists use `.table` in cards, `status_badge`/`item_status_badge`, `shared/_pagination` (replaces the inline item pagination) and `shared/_empty_state`; the item form is split into Details, Photo and Availability cards; category descriptions show under the name.
2026-12-09: Fixes found in a browser test run. (1) Category item counts used `left_joins(:items).group(:id).count`, which counts the empty joined row, so an empty category showed 1; now `Item.group(:category_id).count` (missing ids show 0). (2) Retire and restore use `redirect_back_or_to admin_items_path`, so search, filters and page are kept. (3) The price field showed "4.0" because `BigDecimal#to_s` drops zeros; new `AdminHelper#price_field_value` shows "4.00" and keeps invalid input as typed. Changed `admin/categories_controller.rb`, `admin/items_controller.rb`, `admin_helper.rb`, `admin/items/_form.html.erb`; specs added in `spec/requests/admin/categories_spec.rb`, `spec/requests/admin/items_spec.rb`, `spec/helpers/admin_helper_spec.rb`.
2026-12-10: Delete category and Retire item now confirm in the app's own dialog instead of the browser alert (see doc 08, Later changes). The buttons got `data-confirm-button` ("Delete category", "Retire item"); specs in both admin request specs.
2026-12-10: The admin items list uses `Item.with_image` instead of `with_attached_image`. It loads only the attachment and blob the thumbnails need, so Bullet has no unused preload to report (see 05).
2026-12-10: Demo menu extended in `db/seeds/menu.rb`: new categories Breakfast, Pizza, Pasta and Sides, plus Beef Meatballs in Starters (18 new items, 34 in total). 18 matching Unsplash photos added to `db/seeds/images/` and listed in `SOURCES.md`. Seed data only; no code or schema change.
2026-12-10: Feature 12 audit. Admin category and item params use `params.expect` (a missing or non-hash param gives 400, not 500). `filter_status` lost a dead branch. The items filter form uses two columns from `sm` and four only from `lg` (it overflowed at 768px next to the sidebar). The photo preview `<img>` leaves out `src` when there is no photo (an empty `src` is invalid). Admin titles now read "Items | Admin | Dinner Dash".
2026-12-11: Clearer form errors, from the final browser check. A blank name showed both "can't be blank" and "is too short"; the name length checks on `Category` and `Item` now use `allow_blank: true`. A blank or wrong price also showed "Price cents is not a number"; `Item` now runs `price_input_is_valid` first and skips the `price_cents` check when `price` already has an error, and `config/locales/en.yml` names `price_cents` "Price" (so a negative price reads "Price must be greater than 0"). Seeds and other code that set `price_cents` directly are still checked. Page numbers past the end of the admin items list now redirect to the last page (shared fix, see 05). Specs in `spec/models/item_spec.rb`, `spec/models/category_spec.rb` and `spec/requests/admin/items_spec.rb`.
2026-12-16: `CategoryPolicy` and `ItemPolicy` had one hand-written method per action, each returning `admin?`, plus their own copy of `admin?`. `ApplicationPolicy` now has a private `admin?` and a class macro `allow_admin(*actions)` that defines each action with `define_method`, so each policy is one line (`allow_admin :index?, :new?, ...`). `OrderPolicy` keeps hand-written methods because its rules differ per action; `AdminPolicy` does not inherit from `ApplicationPolicy` and is unchanged. Added guest (nil user) cases to both policy specs.
2026-12-17: Items and categories are now many to many, at the lead's request (one dish, such as Garlic Bread, can sit in Starters and Sides). New join model `Categorization` (`app/models/categorization.rb`, table `categorizations`: `item_id`, `category_id`, both FK, index on `item_id`, unique index on `[category_id, item_id]`) with `has_many :categories, through: :categorizations` on `Item` and `has_many :items, through:` on `Category`. `has_many :through` was chosen over `has_and_belongs_to_many` because the link needs its own query (`Categorization.with_active_category`), a delete restriction and a validation; HABTM has no model and no `dependent:` option, so deleting a category would silently unlink its items. Migrations: `CreateCategorizations`, `BackfillCategorizations` (copies each item's `category_id` with one `INSERT ... SELECT`), `AddUniqueNameIndexToItems` (`lower(name)`), `RemoveCategoryIdFromItems` (its `down` puts back the first category by position); checked up, down and up on development data. Rules: an item needs at least one category; names are unique across the whole menu (the old per-category index could not stay, because an index covers one table only); a category that still holds items cannot be deleted (`has_many :categorizations, dependent: :restrict_with_error`). The admin form shows checkboxes (`collection_check_boxes :category_ids`) for active categories plus inactive ones the item already has (marked "(inactive)"), so saving never drops a link the admin did not untick; the list shows "Starters, Sides" under the Categories header; the category filter and item counts use `categorizations`. Changed `item.rb`, `category.rb`, `admin/items_controller.rb`, `admin/categories_controller.rb`, `admin/items/_form.html.erb`, `admin/items/index.html.erb`, `db/seeds/menu.rb` (finds items by name and only adds a category), `spec/factories/items.rb` (transient `category`). Specs: new `spec/models/categorization_spec.rb`, `spec/migrations/categorizations_migrations_spec.rb`; updated item, category, order item, admin items and admin categories specs and the admin system spec. The ERD (`docs/diagrams/erd.excalidraw`) shows the new `categorizations` table between items and categories.
2026-12-17: Retire and restore are no longer custom member routes, at the lead's request (RESTful routes only). They are a singular nested resource: `resource :retirement, only: [:create, :destroy], module: :items` gives `POST /admin/items/:item_id/retirement` (retire) and `DELETE` on the same path (restore), handled by the new `Admin::Items::RetirementsController` (`app/controllers/admin/items/retirements_controller.rb`, inherits `Admin::BaseController`, `authorize @item, :retire?` / `:restore?`, same notices and `redirect_back_or_to`). `retire`, `restore` and their `set_item` entries left `Admin::ItemsController`; the list buttons use `admin_item_retirement_path(item)` with `method: :post` / `:delete`. `ItemPolicy` is unchanged. Specs moved to `spec/requests/admin/items/retirements_spec.rb`; `spec/routing/nested_resource_routes_spec.rb` checks the new routes and that the old ones are gone.
2026-12-17: The lead asked that model limits be guaranteed in the database too, everywhere or nowhere. Migrations `AddUpperLimitChecksToItemsAndCartItems` (price at most 1,000,000 cents, cart quantity at most 20) and `AddLengthChecksToTextColumns` (`char_length` checks on every text column that has a model length rule, like `users_name_length`) added 12 CHECK constraints. Columns without a model limit stay unlimited. Comments next to each limit say a change now needs a migration too. Specs in `spec/models/database_limits_spec.rb` and `spec/migrations/database_limit_checks_migration_spec.rb`.
2026-12-17: Retired items no longer reserve their names (lead's fix 11). Migration `SkipRetiredItemsInNameIndex` replaced `index_items_on_lower_name` with the partial unique index `index_items_on_lower_name_not_retired` (`WHERE status <> 2`). The name uniqueness validation now compares only items that are not retired and is skipped for a retired item. `Admin::Items::RetirementsController#destroy` uses `update` and redirects with an alert when a restore would duplicate a name, instead of a 500. Specs in `spec/models/item_spec.rb`, `spec/requests/admin/items/retirements_spec.rb` and `spec/migrations/retired_items_name_index_migration_spec.rb`.
2026-12-17: Money columns are `bigint` (lead's request). A 4-byte integer stops at $21,474,836.47; current limits keep an order near $6,000,003 at most, but only through settings kept elsewhere. Migration `ChangeMoneyColumnsToBigint` widened `items.price_cents`, `order_items.unit_price_cents` and `line_total_cents`, and `orders.subtotal_cents`, `delivery_fee_cents` and `total_cents`; NOT NULL and the checks are unchanged. No Ruby change. Specs in `spec/models/money_columns_spec.rb` and `spec/migrations/money_columns_bigint_migration_spec.rb`.
