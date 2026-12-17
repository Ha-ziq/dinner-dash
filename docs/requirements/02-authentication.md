# 02: Authentication

Depends on: 01.

## Goal

Users can sign up, log in, log out, reset a forgotten password, and edit their account. Built on Devise.

## Scope

In: Devise setup, User model with role, sign up with name, login with remember me, logout, password reset by email, account settings page, header account area, admin seed.
Out: authorization rules and admin area (03), cart merge (06), email confirmation on sign up, social login.

## Data model: `users`

| Column | Type | Rules |
|---|---|---|
| `name` | string | null: false |
| `email` | string | null: false, unique index (Devise) |
| `encrypted_password` | string | null: false (Devise) |
| `role` | integer | null: false, default 0 |
| Devise recoverable and rememberable columns | | as generated |
| timestamps | | |

- `enum :role, { customer: 0, admin: 1 }, default: :customer, validate: true`
- Validations: `name` present, length 2 to 60. Email presence, format and uniqueness come from Devise (case insensitive). Password length 8 to 128 (set `config.password_length = 8..128`).
- Devise modules: `database_authenticatable`, `registerable`, `recoverable`, `rememberable`, `validatable`. No `confirmable`, no `lockable`. (Later: feature 14 added `confirmable`; feature 15 added `lockable` and `timeoutable` on 2026-12-17.)

## Devise and Turbo setup (important)

- Set `config.responder.error_status = :unprocessable_entity` and `config.responder.redirect_status = :see_other` in `config/initializers/devise.rb`, otherwise forms break with Turbo.
- Logging out must use a `button_to` with method `delete` (a link will not work with Turbo by default).
- Generate Devise views and restyle them to the UI guidelines. Remove unused views.
- Permit `name` through `devise_parameter_sanitizer` for sign up and account update. Never permit `role`.

## Pages and behavior

### Sign up (`/users/sign_up`)
Fields: name, email, password, password confirmation. On success: signed in, redirect to the stored location or the root page, notice "Welcome, {first name}. Your account is ready." On failure: re-render with field errors, values kept (except passwords).

### Log in (`/users/sign_in`)
Fields: email, password, "Remember me". Generic error on failure ("Email or password is wrong."), never say which one. Links: "Forgot your password?" and "Create an account". After login: redirect to the stored location (`stored_location_for`) or root. (Feature 03 will send admins to the admin dashboard.)

### Log out
Button in the account dropdown. Redirects to root with notice "You are logged out."

### Forgot and reset password
Request form, email with reset link (opens in letter_opener in development), reset form. Same message whether the email exists or not is already Devise behavior when `paranoid` mode is enabled: enable `config.paranoid = true`.

### Account settings (`/users/edit`)
Edit name and email, and change password (needs current password). A "Delete account" button is NOT included.

### Header
- Logged out: "Log in" link and "Sign up" button.
- Logged in: dropdown (Stimulus `dropdown` controller from 01) showing the user's first name, with "My orders" (link target added in 08, render as disabled or hidden until then), "Account settings", and "Log out". The "Admin" link is added in 03.

## Seeds

`db/seeds.rb` creates (idempotently) one admin user. Email and password come from `ENV["ADMIN_EMAIL"]` and `ENV["ADMIN_PASSWORD"]`, with development only defaults (`admin@dinnerdash.test` and a documented dev password). In production, seeds must refuse to create the admin without ENV values. Also seed one sample customer in development.

## Tests

- Model: name validations, role enum and default, email uniqueness (case insensitive), password length.
- Request: sign up (success, invalid, duplicate email), log in (success, wrong password), log out, password reset request and update, account update with and without current password, role cannot be set through params (send `role: admin` and prove it is ignored).
- System: one flow: sign up, see welcome notice, log out, log in again.
- Factory: `:user`, with traits `:admin`.

## Acceptance criteria

- [ ] A new user can sign up, log out, log in, and reset the password (email visible in letter_opener).
- [ ] Turbo does not break any form (errors show with status 422, redirects work).
- [ ] Role cannot be changed by any user input. Test proves it.
- [ ] Admin seed works and is idempotent.
- [ ] Devise pages are restyled and pass the UI checklist.
- [ ] Documentation step done: `docs/implementation/02-authentication.md`, `INDEX.md`, `architecture.md`, end-of-task report.
