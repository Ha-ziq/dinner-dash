# 03: Authorization and admin area

Depends on: 01, 02.

## Goal

Set up Pundit and the admin area shell, so every later feature has a safe place to live. Add proper error pages.

## Scope

In: Pundit setup, base policies, admin base controller, admin layout and sidebar, admin placeholder dashboard, redirects after login by role, error handling and error pages.
Out: real admin pages (04, 09, 11).

## Backend

### Pundit

- Install Pundit. `ApplicationPolicy` denies everything by default. Include `Pundit::Authorization` in `ApplicationController`.
- `AdminPolicy` (headless) with `access?` returning true only for admins.
- `rescue_from Pundit::NotAuthorizedError`: redirect to the previous page or root with alert "You are not allowed to do that." (`status: :see_other`). If the user is not logged in, redirect to the login page instead with alert "Please log in to continue."
- `rescue_from ActiveRecord::RecordNotFound`: render the 404 page.

### Admin area

- Routes: `namespace :admin do root "dashboard#show" ... end`. So `admin_root_path` is `/admin`.
- `Admin::BaseController < ApplicationController`:
  - `before_action :authenticate_user!`
  - `before_action { authorize :admin, :access? }`
  - `layout "admin"`
  - `after_action :verify_authorized`
- `Admin::DashboardController#show` renders a placeholder ("Dashboard coming soon") until feature 11.
- Update `after_sign_in_path_for`: admins go to `admin_root_path` unless a stored location exists, customers go to the stored location or root.

## Frontend

- `layouts/admin.html.erb`: left sidebar with links (Dashboard, Orders, Items, Categories, View storefront), top bar with the admin name and log out button. Mark the current link with `aria-current="page"` and a visible active style. Items that do not exist yet render as plain text marked "soon" or are hidden until their feature is built. Dense spacing as described in the UI guidelines. On mobile, the sidebar collapses behind a menu button.
- Header on the storefront shows an "Admin" link for admins only.
- Error pages `public/404.html`, `public/422.html`, `public/500.html` restyled to match the site (static HTML with inline CSS, same tokens, short plain message, link back home). Also make sure a 404 inside the app renders properly.

## Tests

- Policy specs: `AdminPolicy` for guest, customer, admin. `ApplicationPolicy` denies by default.
- Request specs: guest visiting `/admin` is sent to login, customer visiting `/admin` is sent away with the alert, admin sees the page. After login redirect for admin and customer. Unknown record gives 404.
- Factory trait `:admin` already exists from 02.

## Acceptance criteria

- [ ] Only admins can open any `/admin` URL. Guests go to login, customers get the alert.
- [ ] `verify_authorized` is active for the admin area, so a forgotten `authorize` fails loudly in tests.
- [ ] Admin layout looks right on mobile and desktop and follows the UI guidelines.
- [ ] Custom 404, 422 and 500 pages exist and look consistent.
- [ ] Documentation step done: `docs/implementation/03-authorization-and-admin-area.md`, `INDEX.md`, `architecture.md`, end-of-task report.
