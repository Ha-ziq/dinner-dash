# 14: Email confirmation

Depends on: 02, 06, 07, 10.

## Goal

A customer must prove they own their email address before they can place an order. Signing up, logging in, browsing and filling a cart work right away, exactly as now. Only placing an order waits for the confirmation. A changed email address must also be confirmed before the app uses it.

## Scope

In: Devise `confirmable`, the confirmation email, "Resend confirmation" page, checkout block for unconfirmed users, confirmation of a changed email (reconfirmable), backfill of existing users, seeds, Devise emails sent in the background.
Out: blocking login or browsing for unconfirmed users, deleting accounts that never confirm, an email to the old address when the email changes, rate limiting of resend requests, any change to admin pages.

## Decisions (made by the developer)

- Option b: unconfirmed users may log in and browse but may not place an order. `config.allow_unconfirmed_access_for = nil` (nil means "never block login").
- The confirmation link is valid for 3 days: `config.confirm_within = 3.days`. After that the user requests a new link.
- Changing the email needs confirmation: `config.reconfirmable = true`. Until the new address is confirmed, the old address stays the login and receives all emails.

## Data model: `users` (one migration, reversible)

| Column | Type | Rules |
|---|---|---|
| `confirmation_token` | string | unique index |
| `confirmed_at` | datetime | |
| `confirmation_sent_at` | datetime | |
| `unconfirmed_email` | string | the new address while an email change waits for confirmation |

- The same migration marks every existing user as confirmed (`confirmed_at = CURRENT_TIMESTAMP` where it is null). Existing admins and customers must keep working with no extra step. `down` removes the columns.
- `User` adds `:confirmable` to its Devise modules. Nothing else in the model changes.

## Behavior

### Sign up
- Works as now: the user is signed in, a guest cart still merges into the account (feature 06), and they return to the stored location or the root page.
- Devise sends the confirmation email to the new address.
- Notice: "Welcome, {first name}. Your account is ready. We sent a link to {email} to confirm it."

### Confirmation email
- Subject "Confirm your Dinner Dash email". HTML and text versions, using the shared mailer layout and `email_style` from feature 10 (eyebrow, serif heading, one tomato button "Confirm my email").
- It says the link works for 3 days. When the email is a changed address, the heading says "Confirm your new email address".

### Clicking the link (`GET /users/confirmation?confirmation_token=...`)
- Valid: the account is confirmed (or the new email replaces the old one). Notice "Your email is confirmed. You can now place orders." Signed in: redirect to the root page. Signed out: redirect to log in.
- Link clicked again after confirming: no error page. Notice "Your email is already confirmed." and the same redirect as a valid link.
- Expired or unknown token: the "Resend confirmation" page with a plain error message above the form ("This link has expired. Request a new one below." or "This link is not valid. Request a new one below."). Never a crash or a 404.
- The new email is already taken by another account: show the error, do not change the email.

### Resend confirmation (`/users/confirmation/new`, `POST /users/confirmation`)
- Page in the auth card style: one email field, "Send link" button, link back to log in. Listed on the log in page as "Didn't get the confirmation email?".
- Paranoid mode (already on): the same message whether the email exists or not.
- After a resend, a signed-in user returns to the page they came from (cart or account settings), not to the log in page. A signed-out user goes to log in.
- A new link replaces the old one; the old link stops working.

### Placing an order
- `GET /checkout/new` and `POST /checkout` for an unconfirmed user: redirect to the cart with the alert "Please confirm your email before placing an order. We sent you a link." Nothing is saved and the cart is unchanged.
- `Orders::PlaceOrder` also refuses an unconfirmed user with the same message (the rule holds even if a controller forgets it).
- Cart page for a signed-in unconfirmed user: the "Checkout" button is disabled, with the hint "Confirm your email to place an order." and a "Resend confirmation email" button that sends to their current address.
- Guests are unchanged: "Log in to check out".

### Account settings (`/users/edit`)
- Unconfirmed account: a note "Your email is not confirmed yet." with a "Resend confirmation email" button.
- Email change waiting: a note "Waiting for confirmation of {new email}. Until then we keep using {current email}." The login, order emails and password reset keep using the current email until the link is clicked.
- After saving a new email: notice "Account updated. We sent a link to {new email} to confirm the change."
- Changing the email again before confirming replaces the pending address; only the newest link works.

### Emails sent by Devise
- Devise emails (confirmation and password reset) are queued with `deliver_later`, like the order emails. A slow or blocked mail server must never break sign up, resend or password reset.
- Order emails (feature 10) still go to the user's confirmed `email`, never to `unconfirmed_email`.

## Seeds

- The admin (every environment) and the sample customer (development) are created confirmed and get no confirmation email. Running seeds again confirms a seeded user that is not confirmed yet, and stays idempotent.

## Tests

- Model: unconfirmed user is still active for login; email change is postponed into `unconfirmed_email`; confirming moves it into `email`; a taken email does not replace the old one.
- Migration result: users that existed before have `confirmed_at`.
- Requests: sign up signs in, sends one confirmation email (enqueued) and merges a guest cart; confirm with valid, expired and unknown tokens; resend for signed-in (back to the previous page) and signed-out users, same message for unknown emails; checkout new and create redirect unconfirmed users and do not change the cart; confirmed users check out as before; account settings email change and its notice.
- Service: `Orders::PlaceOrder` refuses an unconfirmed user and queues no order email.
- Mailer: confirmation email subject, recipient (the new address for an email change), link and both parts.
- System: sign up, see checkout blocked, open the confirmation link from the email, then place an order.
- Existing suites keep passing. The user factory creates confirmed users by default, with an `:unconfirmed` trait. Specs that read Devise emails immediately must run the queued jobs instead.

## Acceptance criteria

- [ ] A new customer can browse and fill a cart right away but can place an order only after clicking the link in their email.
- [ ] An expired or used link shows a clear way to get a new one.
- [ ] A changed email is used only after the new address is confirmed; until then everything goes to the old one.
- [ ] Existing accounts, the seeded admin and the sample customer keep working without confirming.
- [ ] Sign up, password reset and resend still work when the mail server is unreachable.
- [ ] Nothing in features 02, 06, 07 and 10 breaks: the full suite passes.
- [ ] Documentation step done: `docs/implementation/14-email-confirmation.md`, `INDEX.md`, `architecture.md`, the "Later changes" of docs 02, 06, 07 and 10, README, end-of-task report.
