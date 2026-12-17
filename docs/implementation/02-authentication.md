# 02: Authentication

- Status: done
- Date: 2026-12-08
- Branch: Not available (this workspace has no Git metadata)
- Requirement file: docs/requirements/02-authentication.md

## 1. What this feature does

Users can create an account, sign in, sign out, and recover a forgotten password.
They can update their name, email, and password in account settings.
New users are customers by default; an admin account is created through seeds.
Authentication uses Devise and the shared header shows links for the current sign-in state.

## 2. Talking points for my lead

- Devise handles password authentication, registration, sessions, and password recovery.
- The `User` model adds a name and a customer/admin role.
- New registrations are always customers because the role is not permitted from form parameters.
- The database also checks the allowed role values and name length.
- Password reset messages do not reveal whether an email address is registered.
- Account settings require the current password before changes are saved.
- The admin and sample customer are created by repeatable seeds, with development-only default credentials.
- Account deletion routes are omitted because account deletion is outside this feature.

## 3. What was built

### Files created

| Path | What it is for |
|---|---|
| `app/controllers/users/registrations_controller.rb` | Adds the personalized sign-up notice |
| `app/models/user.rb` | Defines Devise authentication, role, and name rules |
| `app/views/devise/sessions/new.html.erb` | Sign-in form with remember-me option |
| `app/views/devise/registrations/new.html.erb` | Sign-up form |
| `app/views/devise/registrations/edit.html.erb` | Account settings form |
| `app/views/devise/passwords/new.html.erb` | Password-reset request form |
| `app/views/devise/passwords/edit.html.erb` | New password form and reset-token errors |
| `app/views/devise/shared/_error_messages.html.erb` | Shows a summary when a form has more than three errors |
| `app/views/devise/shared/_field_errors.html.erb` | Shows errors beside their fields |
| `app/views/devise/mailer/reset_password_instructions.html.erb` | HTML password-reset email |
| `app/views/devise/mailer/reset_password_instructions.text.erb` | Plain-text password-reset email |
| `config/initializers/devise.rb` | Configures Devise, password recovery, and Turbo responses |
| `config/locales/devise.en.yml` | Sets the required authentication messages |
| `db/migrate/20261207122245_devise_create_users.rb` | Creates the users table and database constraints |
| `db/schema.rb` | Generated schema reflecting the migrated users table |
| `spec/factories/users.rb` | Defines customer and admin test users |
| `spec/models/user_spec.rb` | Tests user validations, role, and email/password rules |
| `spec/requests/users/registrations_spec.rb` | Tests sign-up and account settings |
| `spec/requests/users/sessions_spec.rb` | Tests sign-in, generic failure, and sign-out |
| `spec/requests/users/passwords_spec.rb` | Tests password reset, including invalid tokens |
| `spec/seeds_spec.rb` | Tests seed idempotency and required production credentials |
| `spec/system/authentication_spec.rb` | Exercises sign-up, sign-out, and sign-in again with the rack_test driver |
| `docs/implementation/02-authentication.md` | Explains this feature |

### Files changed

| Path | What changed and why |
|---|---|
| `app/controllers/application_controller.rb` | Permits only the `name` field for registration and account updates |
| `app/views/shared/_header.html.erb` | Replaces sign-in placeholders with authentication links and an account dropdown |
| `config/routes.rb` | Adds Devise routes and explicitly omits account deletion routes |
| `db/seeds.rb` | Creates an admin and development sample customer idempotently; requires production credentials |
| `spec/rails_helper.rb` | Adds Devise request-test helpers |
| `README.md` | Documents local development accounts and the production seed requirements |
| `docs/architecture.md` | Records the user model, routes, seed variables, and decisions |
| `docs/implementation/INDEX.md` | Adds this feature and its current status |
| `docs/implementation/01-project-setup.md` | Notes that authentication replaced the earlier header placeholders |
| `docs/requirements/02-authentication.md` | Marks the verified acceptance criteria complete |

Removed generated files because confirmation and unlock flows are outside the requirement:

- `app/views/devise/confirmations/new.html.erb`
- `app/views/devise/unlocks/new.html.erb`
- `app/views/devise/mailer/confirmation_instructions.html.erb`
- `app/views/devise/mailer/email_changed.html.erb`
- `app/views/devise/mailer/password_change.html.erb`
- `app/views/devise/mailer/unlock_instructions.html.erb`

The feature adds no gems; Devise was already in the Gemfile from project setup.

## 4. Database changes

`db/migrate/20261207122245_devise_create_users.rb` creates `users`:

| Column | Type | Rules |
|---|---|---|
| `email` | string | Required; unique index; Devise normalizes case |
| `encrypted_password` | string | Required; contains a one-way password hash |
| `reset_password_token` | string | Unique index; used only for password recovery |
| `reset_password_sent_at` | datetime | Tracks when reset instructions were sent |
| `remember_created_at` | datetime | Supports the remember-me option |
| `name` | string | Required; database check allows 2–60 characters |
| `role` | integer | Required; default `0`; database check allows `0` or `1` |
| `created_at`, `updated_at` | datetime | Rails timestamps |

The developer ran this migration in both development and test databases. There are no foreign keys.

## 5. Routes

| Verb | Path | Controller and action | What it does |
|---|---|---|---|
| GET | `/users/sign_up` | `users/registrations#new` | Shows registration |
| POST | `/users` | `users/registrations#create` | Creates a customer account |
| GET | `/users/sign_in` | `devise/sessions#new` | Shows sign-in |
| POST | `/users/sign_in` | `devise/sessions#create` | Starts a session |
| DELETE | `/users/sign_out` | `devise/sessions#destroy` | Ends a session |
| GET | `/users/password/new` | `devise/passwords#new` | Shows the reset request |
| POST | `/users/password` | `devise/passwords#create` | Sends reset instructions |
| GET | `/users/password/edit` | `devise/passwords#edit` | Shows the new password form |
| PATCH, PUT | `/users/password` | `devise/passwords#update` | Saves a reset password |
| GET | `/users/edit` | `users/registrations#edit` | Shows account settings |
| PATCH, PUT | `/users` | `users/registrations#update` | Saves account settings |

No cancel-registration or account-destroy routes are present. Admin and order routes are not part of this feature.

## 6. How it works (step by step)

1. The browser submits the sign-in form from `app/views/devise/sessions/new.html.erb` to `POST /users/sign_in`.
2. `config/routes.rb` sends the request to Devise's sessions controller.
3. Devise checks the submitted email and password against the `User` record and its encrypted password.
4. On success, Devise creates a session and redirects with a `303 See Other` response.
5. The shared header in `app/views/shared/_header.html.erb` sees the signed-in user and shows their first name, account settings, and a DELETE sign-out button.

For registration, `ApplicationController` permits `name` but not `role`; `User` defaults new records to customer. For password recovery, Devise issues a time-limited token and `Devise::Mailer` sends the link through `ApplicationMailer`. In development, Letter Opener displays the email.

## 7. Business rules and edge cases

- A name is required and must be 2–60 characters.
- Passwords must be 8–128 characters.
- Email is required, case-insensitive, and unique.
- A new account always has the customer role. A submitted role is ignored.
- The role is restricted to customer or admin in both Rails and PostgreSQL.
- Sign-up welcomes the user by first name and signs them in.
- A failed sign-in uses the same message for an unknown email and a wrong password.
- Password-reset requests show the same message whether the email exists or not.
- Reset tokens expire after six hours. An invalid token produces a visible field error.
- Updating an account requires the current password. Leaving the new password blank keeps the existing one.
- A user may update their name and email but cannot promote themselves to admin.
- Seeds create an admin in every environment. Outside development, both `ADMIN_EMAIL` and `ADMIN_PASSWORD` must be set.
- Development seeds also create `customer@dinnerdash.test`; the documented shared password is for local development only.
- Email confirmation, account deletion, admin authorization, and order links are not included.

## 8. Key decisions and why

- **Use Devise's standard modules.** They cover the requested authentication flows. Confirmation, lockout, and social login were left out because they are not required.
- **Keep role assignment server-side.** The customer default and strong parameters prevent sign-up requests from assigning admin access.
- **Add database checks.** Model validation improves form feedback; database constraints also protect stored data.
- **Use paranoid password recovery.** The response does not reveal which emails belong to users.
- **Omit delete-account routes, not only the button.** The feature does not include account deletion, so the routes are excluded too.
- **Use Letter Opener in development.** It lets the developer inspect reset emails without sending them to a real mailbox.
- **Use a shared partial for field errors.** Registration, account, and reset forms display errors consistently.

## 9. Gems and libraries used

No gems were added for this feature.

| Gem or library | What it does and why |
|---|---|
| Devise | Already installed in feature 01; provides password authentication, registration, sessions, remember-me, and recovery |
| Action Mailer | Already part of Rails; delivers reset email |
| Letter Opener | Already installed in feature 01; previews development email locally |
| Turbo | Already part of the app; Devise uses `303` redirects and `422` form errors for Turbo-compatible responses |
| Stimulus `dropdown` controller | Reused from feature 01 to open and close the account menu |

## 10. Rails concepts used (new ones only)

- **Devise modules:** A model opts into authentication features by listing modules such as `:database_authenticatable` and `:recoverable`. Only modules needed by this feature are enabled.
- **Strong parameters:** Rails filters form fields before saving. `ApplicationController` permits `name` for registration and account updates but never permits `role`.
- **Enum:** `User` maps the integer role column to readable `customer` and `admin` values. Validation makes unknown role values produce a normal validation error.
- **Database check constraints:** PostgreSQL rejects rows that violate simple rules even if a write bypasses model validation.
- **Devise parameter sanitizer:** This helper adds permitted fields to Devise's own sign-up and account-update forms.
- **Rails seed data:** `db/seeds.rb` uses `find_or_initialize_by` so repeated seed runs do not create duplicate accounts.
- **Turbo form response statuses:** Successful non-GET actions redirect with `303`; invalid submissions render with `422`. See [01-project-setup.md](./01-project-setup.md) for the existing Hotwire setup.
- **FactoryBot traits:** The `:admin` trait changes a factory user to the admin role while keeping ordinary users customers.

## 11. Security and access control

Anyone can register, but registration only creates a customer. Devise protects account settings and password changes behind sign-in. Strong parameters exclude `role`, and PostgreSQL checks role values. The session uses Devise's password hashing; reset tokens are unique and expire. Paranoid recovery uses the same public response for known and unknown emails. Rails CSRF protection remains enabled. `spec/requests/users/registrations_spec.rb`, `spec/requests/users/passwords_spec.rb`, and `spec/requests/users/sessions_spec.rb` cover the main security-sensitive behavior.

This feature does not authorize admin actions. Admin authorization is part of feature 03.

## 12. Tests

| Spec | Coverage |
|---|---|
| `spec/models/user_spec.rb` | Name validation, customer default, allowed roles, case-insensitive email uniqueness, password length |
| `spec/requests/users/registrations_spec.rb` | Sign-up, ignored role input, account authentication and updates |
| `spec/requests/users/sessions_spec.rb` | Sign-in, generic error, remember-me, sign-out |
| `spec/requests/users/passwords_spec.rb` | Same public response for known/unknown emails, email delivery, valid and invalid reset tokens |
| `spec/system/authentication_spec.rb` | Sign-up, sign-out, and sign-in again |
| `spec/seeds_spec.rb` | Development seed idempotency and production credential requirement |

The first RSpec run failed while loading the system spec because `driven_by(:rack_test)` was declared at example-group scope. That is now set in a `before` hook. The next run completed 26 examples and found two incorrect expectations: an unauthenticated GET returns `302 Found`, and an invalid sign-in renders with `422 Unprocessable Content`. The specs now expect those statuses. The deprecated `:unprocessable_entity` status matcher was also replaced with `:unprocessable_content`.

The developer reran the full suite after these corrections:

```text
26 examples, 0 failures
```

The agent shell cannot independently connect to PostgreSQL because the password is available only in the developer's PowerShell session.

Other checks in this task:

- `bundle exec rubocop`: `41 files inspected, no offenses detected`
- `bundle exec brakeman -q`: `Security Warnings: 0`; `No warnings found`
- `bundle exec rails tailwindcss:build`: completed successfully
- `ruby bin/rails routes`: authentication routes loaded and account deletion routes were absent

The full suite has passed in the developer's PostgreSQL-configured PowerShell session. The developer confirmed all browser checks: sign-up/login/logout, account settings, password reset email, responsive sizes, keyboard access, and form errors.

## 13. How to try it manually

1. The developer applied the migration in development and test. The full RSpec suite passes.
2. Run `ruby bin/rails db:seed` in development. The local accounts are `admin@dinnerdash.test` and `customer@dinnerdash.test`; their development-only password is `DinnerDash-Local-2026!`.
3. Start the app with `bin/dev` from Git Bash on Windows and open `http://localhost:3000`.
4. Create an account, confirm the welcome message, sign out, and sign in again.
5. Request a password reset and inspect the email in Letter Opener. Follow the link and save a new password.
6. Open account settings, change the name or email using the current password, and confirm the change.
7. Check the header and forms at 360px, 768px, and 1280px, then verify keyboard focus and validation errors. The developer confirmed these browser checks.

## 14. UI notes

The sign-in, sign-up, account settings, reset request, and new password pages use the shared warm color tokens, compact headings, visible labels, focus rings, field errors, and `form_with`. The header reuses the dropdown controller for mobile navigation and the signed-in account menu. Reset email has both HTML and plain-text versions.

The developer confirmed the UI checklist in the browser: the authentication flows work, reset mail is visible in Letter Opener, responsive sizes were checked, and keyboard access and form errors were verified. An earlier development-server root-route error was resolved by restarting the server.

## 15. Changes to earlier features

Feature 02 changed the shared header created in feature 01: the login and sign-up placeholders became working links, and signed-in users now see an account dropdown. This change is also recorded in [01-project-setup.md](./01-project-setup.md). The cart remains a placeholder.

## 16. Known limitations and follow ups

- Authorization rules and the admin area remain out of scope until feature 03.
- The development seed password is public and must never be used in production.

## Change log

- 2026-12-07: Added Devise authentication, password recovery, account settings, seeds, tests, and documentation.
- 2026-12-07: Recorded the applied migrations and fixed the system spec driver setup after the first full-suite attempt.
- 2026-12-07: Corrected request specs to match the observed 302 and Turbo 422 responses, and removed deprecated status matcher aliases.
- 2026-12-07: Recorded the developer's passing 26-example RSpec run and the initial root-route issue; the route issue was resolved by restarting the development server and browser checks were confirmed on 2026-12-08.
- 2026-12-08: Developer confirmed all browser authentication, reset-email, responsive, keyboard, and form-error checks; marked feature acceptance criteria complete.
- 2026-12-08: UI redesign. Devise pages now render inside the `shared/_auth_card` partial layout and use the `field`/`btn` component classes; "Forgot your password?" sits next to the password label; the reset email was restyled. Labels, copy and behavior are unchanged.
- 2026-12-10: Feature 12 changed the reset email subject to "Reset your Dinner Dash password" (matches its heading) and made the Devise page titles end with "| Dinner Dash" (the layout adds it). When a dropdown closes with Escape, focus returns to its button.
- 2026-12-11: Feature 14 added Devise `confirmable`: sign up still signs in, but the notice now names the email and a confirmation email is queued; changing the email waits for the new address to be confirmed; Devise emails are queued with `deliver_later`. See [14-email-confirmation.md](14-email-confirmation.md).
- 2026-12-11: The sign up and account name field showed both "can't be blank" and "is too short" when empty; `User#name` length now uses `allow_blank: true`. Spec in `spec/models/user_spec.rb`.
- 2026-12-17: Feature 15 (lead's request) added Devise `lockable` (5 wrong passwords lock the account for 1 hour or until the emailed unlock link) and `timeoutable` (30 idle minutes), set `remember_for` to 2 weeks without extension, and put Rack::Attack limits on login and email requests. The login page links to the new unlock page. See [15-rate-limiting-and-session-security.md](15-rate-limiting-and-session-security.md).
