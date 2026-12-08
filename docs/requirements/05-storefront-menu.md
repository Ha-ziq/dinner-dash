# 05: Storefront menu

Depends on: 04.

## Goal

Anyone, logged in or not, can browse the menu, filter by category, search, and open an item page. The menu is the home page.

## Scope

In: public menu page, category filter, search, sorting, pagination, item detail page, empty states, page titles.
Out: working add to cart (06). Render the "Add" controls now but keep them disabled or hidden until feature 06 wires them. Record this in the implementation doc.

## Routes

```
root "menu#index"
resources :items, only: [:show]        # storefront item page, uses to_param
```

(Rename or remove the placeholder `HomeController` from feature 01.)

## Backend

- `MenuController#index` params: `category` (slug), `q` (search text), `sort` (`name`, `price_asc`, `price_desc`, default `name`), `page`.
- Query: items that are not retired and belong to an active category. Apply search, category and sort. Use `Item.visible`, `search`, `in_category` scopes and `includes(:category).with_attached_image`. Paginate with Pagy, 12 per page.
- Category list for the filter: active categories that have at least one visible item, ordered by position.
- Unavailable items are shown but marked "Sold out".
- `ItemsController#show`: find among visible items in active categories only. Retired item or inactive category gives the 404 page. Also load up to 4 more items from the same category.
- Search input is sanitized (`sanitize_sql_like`), trimmed, and limited to 60 characters.
- No authentication needed.

## Frontend

### Menu page
- Page `<title>`: "Menu | Dinner Dash". One `h1` ("Menu").
- Toolbar: category chips (All plus each category) that scroll horizontally on mobile, search field, sort select. The active chip is clearly marked.
- Results sit in a Turbo Frame (`menu_results`). Changing category, sort, or typing in search (300ms debounce through a Stimulus `search` controller) updates only the frame and the URL (`data-turbo-action="advance"`), so back button and sharing work.
- Grid of item cards: 1 column on mobile, 2 on small tablets, 3 on desktop, 4 on wide screens. Card content as defined in `docs/ui-guidelines.md`.
- Show result count when searching ("5 items for 'pizza'"). Empty state: "No items match your search." with a "Clear filters" link.
- Pagination controls under the grid (Pagy, styled with our tokens, keyboard accessible).

### Item page
- Breadcrumb (Menu, category, item), large image (fixed ratio), name, category link, full description, price, quantity selector and "Add to cart" button (wired in 06), "More from {category}" row of up to 4 cards.
- "Sold out" state with the button disabled and a short message.
- No image: neutral placeholder block as in the UI guidelines.

## Tests

- Request: menu lists only visible items from active categories, filters by category, searches (case insensitive, special characters like `%` and `_` are treated literally), sorts, paginates, handles bad params (unknown category shows empty state, not an error). Item page for retired item and inactive category is 404. Unavailable items appear marked.
- Scope specs for `search` and `visible`.
- System: visit menu as guest, filter by category, search, open an item.
- Bullet must not complain (no N+1).

## Acceptance criteria

- [x] Menu loads fast and shows only what customers should see.
- [x] Filtering, searching and sorting update results without a full page reload, and URLs are shareable.
- [x] Item page works, 404 for hidden items.
- [x] Layout is good at 360px, 768px, 1280px. Follows the UI guidelines and passes the UI checklist.
- [x] Documentation step done: `docs/implementation/05-storefront-menu.md`, `INDEX.md`, `architecture.md`, end-of-task report.
