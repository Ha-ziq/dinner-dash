# 03: Authorization and admin area

- Status: done | Date: 2026-12-08 | Branch: feature/03-authorization-and-admin-area
- Requirement file: docs/requirements/03-authorization-and-admin-area.md

## 1. What was done

Added default-deny policies and protected `/admin` with a shared controller.
Admins see a placeholder dashboard and responsive sidebar; customers are redirected with an alert.
Sign-in redirects respect a stored location, otherwise admins go to `/admin` and customers to `/`.
Added themed static error pages and an in-app 404 response.

## 2. How it works

1. `config/routes.rb` sends `GET /admin` to `Admin::DashboardController#show`.
2. `Admin::BaseController` requires a signed-in user and authorizes the headless `AdminPolicy`.
3. Pundit calls `AdminPolicy#access?`; only a user with the admin role is allowed.
4. `verify_authorized` checks that each action in the admin area called `authorize`.
5. The dashboard renders in `layouts/admin.html.erb`; the mobile menu uses the existing Stimulus dropdown controller.
6. `ApplicationController` redirects authorization failures and renders `public/404.html` for missing records.
7. `after_sign_in_path_for` returns a stored path or the role-specific default.

## 3. Files and database

- Created: `app/policies/application_policy.rb`, `app/policies/admin_policy.rb`: default and admin access rules.
- Created: `app/controllers/admin/base_controller.rb`, `app/controllers/admin/dashboard_controller.rb`: shared guard and placeholder action.
- Created: `app/views/admin/dashboard/show.html.erb`, `app/views/layouts/admin.html.erb`: dashboard and responsive admin shell.
- Created: `spec/policies/application_policy_spec.rb`, `spec/policies/admin_policy_spec.rb`: policy examples.
- Created: `spec/requests/admin/dashboard_spec.rb`, `spec/controllers/application_controller_spec.rb`: access, redirect, and error-handler examples.
- Changed: `app/controllers/application_controller.rb`: Pundit setup, error handlers, role-based sign-in redirect.
- Changed: `config/routes.rb`: admin namespace root.
- Changed: `app/views/shared/_header.html.erb`: admin-only link.
- Changed: `public/404.html`, `public/422.html`, `public/500.html`: branded static error pages.
- Changed: `spec/requests/users/sessions_spec.rb`: admin and stored-location redirects.
- Changed: `README.md`: current feature list.
- Changed: `docs/architecture.md`, `docs/implementation/INDEX.md`: current app structure and feature status.
- Created: `docs/implementation/03-authorization-and-admin-area.md`: feature walkthrough and verification state.
- Database: None. Pundit was already installed in feature 01; no gem was added.

## 4. Rules and edge cases

- Guests are redirected to sign-in by Devise; signed-in customers cannot enter `/admin`.
- Pundit authorization errors show a short alert; signed-in users return to a safe referrer or `/`.
- Standard model policy actions deny access unless a feature policy overrides them.
- Missing Active Record records render the static 404 with status 404.
- Orders, items, and categories are labeled "soon"; no future admin pages were built.

## 5. Decisions and assumptions

- Used the existing Pundit gem and dropdown Stimulus controller; no new dependencies or JavaScript behavior were needed.
- Kept not-yet-built sidebar destinations as text marked "soon", as allowed by the requirement.

## 6. Tests

- Added policy, admin access, error-handler, and sign-in redirect specs.
- `bundle exec rspec`: `38 examples, 0 failures` (run by the developer).
- `bundle exec rubocop`: 49 files inspected, no offenses. `bundle exec brakeman -q`: 0 warnings. Tailwind build completed.

## 7. Try it

1. Configure PostgreSQL in a local PowerShell session and run `ruby bin/rails db:seed`.
2. Start the app using `bin/dev`.
3. Sign in as `admin@dinnerdash.test` with the local development password documented in README.
4. Open `/admin` and check the dashboard, sidebar, menu button, and storefront link. The developer confirmed the front end works.
5. Sign out, sign in as the sample customer, and confirm the Admin link is absent and `/admin` redirects away.

## 8. Say it to my lead

Pundit policies keep authorization rules on the server. The admin area uses one base controller, so each admin page inherits sign-in and admin checks. After login, admins land on the dashboard while customers go to the storefront unless they had a saved destination. Missing records and common server errors now have simple branded pages.

## Later changes

2026-12-08: Replaced unrouted anonymous controller specs with routed `HomeController#index`; developer then ran the full suite with 38 examples and no failures.
2026-12-08: UI redesign. Admin layout has a forest sidebar with icons (`AdminHelper#admin_nav_link`, sticky on desktop) and a top bar with an avatar; the dashboard uses `shared/_page_header` and links to items and categories.
2026-12-10: A guest who opened `/admin`, then logged in as a customer, saw "You are already signed in." The not-allowed redirect went back to the referer, which was the login form. `user_not_authorized` now sends signed-in users to the menu when the referer is a `/users` page; other cases still go back. Covered by `spec/controllers/application_controller_spec.rb` and `spec/system/authentication_spec.rb`.
