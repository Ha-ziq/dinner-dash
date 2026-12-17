# 05: Storefront menu

Status: done | Date: 2026-12-08 | Branch: set by developer
Requirement: [05-storefront-menu.md](../requirements/05-storefront-menu.md)

## 1. What was done
The menu is now the home page. Anyone can browse items, filter by category, search, sort, and page through results.
Each item has its own page with a breadcrumb, details, and up to 4 more items from the same category.
Sold out items are shown and marked. Retired items and inactive categories are hidden. "Add" controls are shown but disabled until feature 06.

## 2. How it works
1. Browser sends `GET /?category=mains&q=soup&sort=price_asc`. `config/routes.rb` sends it to `MenuController#index`.
2. The controller trims the search to 60 characters, accepts only known sort keys, and finds the category by slug.
3. It builds the list with scopes: `Item.on_menu` (not retired, active category), `in_category`, `search` (`ILIKE` with `sanitize_sql_like`), `sorted_for_menu`, plus `with_image` (preloads the image attachment and blob) to avoid N+1. Pagy returns 12 per page.
4. `app/views/menu/index.html.erb` renders the filter form and the results inside a Turbo Frame named `menu_results`.
   Turbo Frame: a part of the page that Turbo replaces on its own, without reloading the whole page.
5. `search_controller.js` (Stimulus) submits the form after a 300ms pause in typing, or right away when a chip or sort changes. `data-turbo-action="advance"` updates the URL, so the back button and shared links work.
6. Cards come from `items/_card.html.erb`. Clicking one opens `GET /items/12-roast-chicken`, handled by `ItemsController#show`, which finds the item only within `Item.on_menu`. Hidden items raise `RecordNotFound`, which shows the 404 page.

## 3. Files and database
- Created: `app/controllers/menu_controller.rb`, `app/controllers/items_controller.rb` : menu list and item page.
- Created: `app/views/menu/index.html.erb`, `app/views/items/show.html.erb` : menu page and item page.
- Created: `app/views/items/_card.html.erb`, `_image.html.erb`, `_sold_out_badge.html.erb` : item card, image or letter placeholder, badge.
- Created: `app/views/shared/_pagination.html.erb` : Previous / Next pagination that keeps filters.
- Created: `app/javascript/controllers/search_controller.js` : debounced form submit.
- Created: `spec/requests/menu_spec.rb`, `spec/requests/items_spec.rb`, `spec/system/storefront_menu_spec.rb`.
- Changed: `app/models/item.rb` (scopes `on_menu`, `sorted_for_menu`, `MENU_SORT_ORDERS`), `app/models/category.rb` (scope `with_visible_items`), `config/routes.rb` (root is `menu#index`, item `show`).
- Changed: `spec/models/item_spec.rb`, `spec/models/category_spec.rb` : scope specs. `spec/controllers/application_controller_spec.rb` : now uses `MenuController` (feature 03 spec).
- Removed (feature 01): `app/controllers/home_controller.rb`, `app/views/home/index.html.erb`, `spec/requests/home_spec.rb`.
- Database: None. Gems added: None.

## 4. Rules and edge cases
- Unknown or hidden category slug: empty state "No items match your search." with "Clear filters". No error.
- `%` and `_` in search are matched literally. Bad `sort` falls back to name. Bad `page` (`abc`, `999`) gives page 1 or an empty page, never an error.
- Category chips list only active categories with at least one non-retired item, ordered by position.
- Empty menu with no filters: "The menu is empty right now."
- No login is needed. No Pundit check, because both pages are public and read-only.

## 5. Decisions and assumptions
- Category chips are radio buttons in the same form as search and sort, so all three filters always stay in sync.
- Pagination, card and "Clear filters" links leave the frame (`_top`) so the new page opens at the top.
- The menu does not use `includes(:category)`: cards never show the category, and Bullet raises on unused eager loading.
- Admin item pagination was not switched to the new shared partial, to avoid changing feature 04. Candidate for feature 12.

## 6. Tests
`bundle exec rspec`: `103 examples, 0 failures` (developer run). RuboCop: 73 files, no offenses. Brakeman: 0 warnings. Developer confirmed the front end works.

## 7. Try it
1. `ruby bin/rails db:seed`, then `bin/dev`, and open `http://localhost:3000` (no login needed).
2. Click category chips, type in Search, change Sort; the URL changes and Back works.
3. Search for `zzz` to see the empty state, then click "Clear filters".
4. Open an item, check the breadcrumb and "More from" row. Retire it in admin and reload: 404.
5. Check 360px, 768px and 1280px widths and keyboard use (Tab, arrow keys on chips).

## 8. Say it to my lead
The menu is the home page and is built from model scopes, so only visible items from active categories ever show. Filters live in one GET form, and Turbo Frames swap only the results while keeping the URL shareable. Search input is trimmed, limited, and escaped before it reaches SQL. Hidden items give a 404 because the item page looks them up through the same scope.

## Later changes
2026-12-08: Fixed two spec expectations (plain quotes in the result count, Turbo Frame attribute order); then the full suite passed.
2026-12-08: UI redesign. The menu h1 moved into a forest `:banner` band; the search field has an icon and joins the Search button; chips use `.chip`; results get a heading row (category or "All dishes", description, count), so cards use h3; card, item page and empty states restyled.
2026-12-09: Menu banner text "Online ordering opens soon." replaced with "Order for delivery or pickup.", since feature 07 made ordering live. Changed `app/views/menu/index.html.erb`.
2026-12-10: The browser console showed Bullet "AVOID eager loading" hints on the menu. `with_attached_image` also preloads the stored variant records, which only the separate image request reads. The menu and item page now use the new `Item.with_image` scope (`includes(image_attachment: :blob)`, the same preload the cart already used), and the test Bullet safelist that hid this was removed.
2026-12-10: Feature 12 found the menu scrolled sideways at 360px once there were eight categories: the chips `fieldset` grew to fit its content. It now has `min-w-0`, like the admin orders tabs, so the chip row scrolls inside itself.
2026-12-11: Final browser check of the live site found that a page number past the last page showed "The menu is empty right now." Pagy now raises `Pagy::RangeError` (`raise_range_error` in `config/initializers/pagy.rb`) and `ApplicationController#redirect_to_last_page` redirects to the last page, keeping category, search and sort. Specs in `spec/requests/menu_spec.rb` (including one that a `host` key in the query cannot send the redirect off the site).
2026-12-17: Items can be in several categories (see doc 04, Later changes). An item is on the menu, and can be bought, while at least one of its categories is active. `Item.on_menu`, `purchasable` and `in_category` now use a subquery on `categorizations` (`where(id: ...)`) instead of a join, so an item in two active categories shows once and Pagy's count stays right; `in_category` also takes a list of ids. `Item#menu_categories` gives the active categories by position. The item page links every one of them, the breadcrumb uses the first, and "More from Starters and Sides" draws related items from all of them. `Category.with_visible_items` and the cart's preload (`includes(item: :categories)`) changed with it. Changed `items_controller.rb`, `items/show.html.erb`, `cart.rb`; specs in `spec/requests/items_spec.rb` and `spec/requests/menu_spec.rb`.
2026-12-17: Feature 15 found that "Add" after an expired session changed only the results frame, so the header still showed the user and the "session expired" message was lost. The `menu_results` frame now has `target: "_top"` (like the admin orders frame): forms inside it act on the whole page, while the search form still targets the frame. Changed `menu/index.html.erb`; spec in `spec/requests/menu_spec.rb`.
