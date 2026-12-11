# 14: Email confirmation

Status: done | Date: 2026-12-11 | Branch: set by developer
Requirement: [14-email-confirmation.md](../requirements/14-email-confirmation.md)

## 1. What was done
A new customer gets a "Confirm your email" link and must click it before placing an order. Signing up, logging in, browsing and the cart work at once, as before. A changed email is used only after the new address is confirmed. Every account that existed before this feature counts as confirmed.

## 2. How it works
1. `POST /users` (`Users::RegistrationsController`, Devise) creates the user with `confirmed_at` empty and a `confirmation_token`. `config.allow_unconfirmed_access_for = nil` keeps the account active, so Devise signs them in and the guest cart merges as before.
2. Devise's `after_commit` calls `User#send_devise_notification`, which queues `Devise::Mailer.confirmation_instructions` with `deliver_later` (never inside the request).
3. Checkout: `CheckoutsController#redirect_unless_email_confirmed` sends an unconfirmed user to the cart; `Orders::PlaceOrder` refuses them too (`UNCONFIRMED_EMAIL`). `carts/_summary` shows the note, a disabled Checkout and a resend button.
4. The link `GET /users/confirmation?confirmation_token=...` hits `Users::ConfirmationsController#show`. `User.confirm_by_token` sets `confirmed_at` (or moves `unconfirmed_email` into `email`). Errors become one plain sentence on the resend page.
5. Resend: `POST /users/confirmation` (`create`). `User#resend_confirmation_instructions` clears the old token, so every resend is a fresh 3-day link. Signed-in users go back to `return_to` (cart or account settings only).
6. Email change: Devise `reconfirmable` keeps `email` and stores the new address in `unconfirmed_email` until its link is clicked. Account settings shows a waiting note.
   confirmable: a Devise module that stores a token and a confirmed time, and checks the link.

## 3. Files and database
- Created: `app/controllers/users/confirmations_controller.rb`, `app/views/devise/confirmations/new.html.erb`, `app/views/devise/mailer/confirmation_instructions.{html,text}.erb`, `app/views/shared/_resend_confirmation_button.html.erb`.
- Changed: `user.rb` (`:confirmable`, `send_devise_notification`, `resend_confirmation_instructions`), `config/initializers/devise.rb` (`allow_unconfirmed_access_for = nil`, `confirm_within = 3.days`), `config/routes.rb`, `config/locales/devise.en.yml`, `users/registrations_controller.rb` (notices with the email), `db/seeds/users.rb`.
- Changed (earlier features): `checkouts_controller.rb`, `orders/place_order.rb` (07), `carts/_summary.html.erb` (06), `devise/registrations/edit`, `devise/sessions/new` (02).
- Database: `AddConfirmableToUsers`: `confirmation_token` (unique index), `confirmed_at`, `confirmation_sent_at`, `unconfirmed_email`; marks all existing users confirmed. Reversible.
- Gems added: None (confirmable is part of Devise).

## 4. Rules and edge cases
- Unconfirmed: can log in, browse, fill a cart and see orders; checkout page and `POST /checkout` redirect to the cart with an alert, nothing saved.
- Link older than 3 days: "This link has expired." with the resend form. Unknown or blank token: "This link is not valid." Second click: "Your email is already confirmed."
- Resend: same answer for unknown emails (paranoid). Confirmed accounts get nothing. The old link stops working.
- Email changed twice: only the newest link works. New address taken meanwhile: shown as an error, old email kept.
- Until a change is confirmed, login, order emails and password reset use the old email. Seeded admin and sample customer are created confirmed.
- `return_to` is only accepted when it is exactly `/cart` or `/users/edit`, so it can never redirect to another site.

## 5. Decisions and assumptions
- Option b, 3-day links and reconfirmation were chosen by the developer (see the requirement).
- Fresh token on every resend (Devise would resend the same link with the old expiry): matches the requirement and gives a full 3 days.
- Devise emails use `deliver_later`, so a blocked mail port cannot break sign up or reset. The password-reset spec now runs the queued job.

## 6. Tests
New: `spec/requests/users/confirmations_spec.rb`, `spec/mailers/devise_confirmation_mailer_spec.rb`, `spec/migrations/add_confirmable_to_users_spec.rb`. Added to: `user_spec`, `registrations_spec`, `passwords_spec`, `carts_spec`, `checkouts_spec`, `place_order_spec`, `seeds_spec`, `spec/system/checkout_spec.rb` (sign up, blocked, click the emailed link, order). Factory users are confirmed; trait `:unconfirmed`.
Last full run: `519 examples, 0 failures`. RuboCop 145 files, no offenses. Brakeman 0 warnings.

## 7. Try it
1. `bin/dev` with Letter Opener. Add an item as a guest, sign up: the notice names your email and the confirmation email opens.
2. Open the cart: Checkout is disabled with "Confirm your email to place an order." Try "Resend confirmation email".
3. Click the link in the email: "Your email is confirmed." Checkout now works. Click it again: "already confirmed".
4. In account settings, change the email: a waiting note appears and the link goes to the new address.

## 8. Say it to my lead
We use Devise's confirmable module. A new customer can sign in and browse right away, but the checkout controller and the order service both refuse to place an order until the email link is clicked. Links last 3 days and every resend makes a new one. An email change only takes effect once the new address is confirmed. Existing accounts were marked confirmed in the migration, and Devise emails go through the background queue so a mail problem never breaks sign up.

## Later changes
None yet.
