# 04: Categories and items (admin)

Depends on: 03.

## Goal

Admins can create and manage the menu: categories and items with prices and images. Items are retired, not deleted.

## Scope

In: Category and Item models, Active Storage image, admin CRUD pages, retire and restore, filters, seeds with sample menu.
Out: customer facing menu (05).

## Data model

### `categories`

| Column | Type | Rules |
|---|---|---|
| `name` | string | null: false, unique (case insensitive index on lower(name)) |
| `slug` | string | null: false, unique index, generated from name |
| `description` | text | optional |
| `position` | integer | null: false, default 0 |
| `active` | boolean | null: false, default true |

- Validations: name present, length 2 to 40, unique (case insensitive). `position` integer >= 0.
- `before_validation` generates `slug` from the name with `parameterize` when blank or when name changes. Slug must stay unique (validation + index).
- `has_many :items, dependent: :restrict_with_error`.
- Scopes: `active`, `ordered` (by position, then name).

### `items`

| Column | Type | Rules |
|---|---|---|
| `category_id` | bigint | null: false, FK, index |
| `name` | string | null: false |
| `description` | text | optional, max 500 |
| `price_cents` | integer | null: false, check `> 0` |
| `status` | integer | null: false, default 0 |

- `enum :status, { available: 0, unavailable: 1, retired: 2 }, default: :available, validate: true`
  - available: shown and can be ordered.
  - unavailable: shown as "Sold out", cannot be ordered (temporary).
  - retired: hidden from customers, kept for old orders.
- Validations: name present, length 2 to 80, unique within a category (case insensitive). Price present, greater than 0 and at most 10000.00.
- Virtual attribute `price` (decimal, in main currency units): the form uses it. Setter converts to `price_cents` with rounding to the nearest cent. Getter returns `price_cents / 100.0` as BigDecimal. Invalid input (letters, negative) must produce a clear validation error, not an exception.
- `has_one_attached :image`. Validate on the server: content type png, jpeg or webp, size up to 5 MB. Define a variant for a thumbnail (about 200px wide) and a card image (about 600px wide).
- `to_param` returns `"#{id}-#{name.parameterize}"` (Rails `find` accepts it).
- Scopes: `visible` (not retired), `purchasable` (available), `search(term)`, `in_category`. Search is case insensitive on name and description using `ILIKE` with `sanitize_sql_like`.
- Never delete items. No destroy action or route for items.

## Routes

```
namespace :admin do
  resources :categories, except: [:show]
  resources :items, except: [:show, :destroy] do
    member do
      patch :retire
      patch :restore
    end
  end
end
```

## Admin pages

### Categories
- Index: table with name, description (short), item count, position, active badge, actions (Edit, Delete). Sorted by position. Delete only works when the category has no items (any status). If it has items, show the message "This category has items. Deactivate it instead." Deactivating hides it from customers.
- New and edit: name, description, position, active checkbox.

### Items
- Index: table with thumbnail, name, category, price, status badge, actions (Edit, Retire or Restore). Filters: search text, category, status (including retired, with default "not retired"). Pagination 20 per page. Filters keep working with pagination.
- New and edit: name, category (select, active categories), description, price (decimal input with currency symbol shown), status (available or unavailable only), image upload with a preview of the current image and a Stimulus `image_preview` controller for the new file. Option to remove the current image.
- Retire: button with confirm text "Retire this item? Customers will no longer see it. Old orders are not affected." Restore: sets status to available.
- After create or update, redirect to the items index with a notice.

## Seeds

Idempotent seed of 4 categories (Starters, Mains, Desserts, Drinks) and about 16 sample items with realistic names, descriptions and prices. If a file `db/seeds/images/<item-slug>.jpg` exists, attach it, otherwise skip (items can have no image). Do not download images from the internet.

## Tests

- Model: all validations, slug generation, enum values, price setter (valid, invalid, rounding), image validation (type, size), scopes, `restrict_with_error` on categories.
- Policy: `CategoryPolicy`, `ItemPolicy` (admin only).
- Request: every action for guest, customer, admin. Invalid params give 422. Retire and restore. Filter combinations. No route exists for destroying items.
- System: admin creates a category, creates an item with an image, retires it.
- Factories: `:category`, `:item` with traits `:unavailable`, `:retired`, `:with_image`.

## Acceptance criteria

- [x] Admin can fully manage categories and items with images through the UI (request/system specs).
- [x] Items cannot be deleted, only retired and restored.
- [x] A category with items cannot be deleted.
- [x] Prices are stored as cents and typed as decimals in the form.
- [x] Image validation works, thumbnails render, no N+1 on the index (use `with_attached_image` and `includes(:category)`). Image validation and index checks pass; developer confirms image transformation works.
- [x] Seeds create a usable demo menu.
- [x] Admin UI uses the dense admin layout and UI tokens; developer confirms frontend and keyboard navigation work, and table-only horizontal scrolling on small screens is expected.
- [x] Documentation step done: `docs/implementation/04-categories-and-items-admin.md`, `INDEX.md`, `architecture.md`, end-of-task report.
