# 15: Rate limiting and session security

Depends on: 02, 14. Requested by the lead on 2026-12-17.

## Goal

Stop password guessing and request flooding, and make logins expire. Today a user can try passwords forever, any endpoint can be called as fast as a client likes (some of them send email), and a login never ends while the browser keeps its cookie.

## Scope

In: Devise `lockable` (account lock after failed logins), Devise `timeoutable` (idle session expiry), an explicit "remember me" lifetime, IP and email based throttling with the `rack-attack` gem, the unlock email and page, a 429 page.
Out: CAPTCHA, two-factor login, an admin screen to see or clear locks, IP block lists, an absolute session lifetime for remembered users beyond `remember_for`, changing who can see what (feature 03).

## Decisions (made by the developer)

- Throttling uses `rack-attack` (approved gem), not the Rails 8 `rate_limit` controller macro: one file covers every endpoint, including Devise's own controllers, without subclassing them.
- Lock after 5 failed logins. Unlock by email link or automatically after 1 hour (`unlock_strategy = :both`), so a stranger cannot lock someone out for good.
- Idle timeout of 30 minutes for every user, admins included.
- "Remember me" stays. A remembered user skips the idle timeout, but the remember cookie now has an explicit lifetime of 2 weeks that is not extended by activity.

## Data model: `users` (one migration, reversible)

| Column | Type | Rules |
|---|---|---|
| `failed_attempts` | integer | `null: false`, default 0 |
| `unlock_token` | string | unique index |
| `locked_at` | datetime | |

`User` adds `:lockable` and `:timeoutable`. Existing users start with 0 failed attempts and are not locked.

## Behavior

Since 2026-12-17 (lead's security review, fix A): `emails/email` allows 3 email-sending requests per hour to one address, from any IP; checkout's personal fields and the sign-up name are filtered from logs; production answers only `APP_HOST` (and `/up`); Action Mailbox, Action Text and Action Cable are not loaded. Fix B: a Content Security Policy is enforced (first written as report-only, switched to blocking the same day) (scripts and styles only from the app itself with a per-response nonce, images also from `blob:`, no plugins, no framing); views use no inline style attributes.

### Account lock (`lockable`)
- Each wrong password for an existing account adds 1 to `failed_attempts`. A successful login resets it to 0.
- The 5th wrong password locks the account and queues one unlock email. More attempts while locked send no more emails.
- While locked, even the correct password is refused. Paranoid mode (feature 02) stays on, so the message is still "Email or password is wrong." and nobody learns whether an email exists or is locked. The email tells the real owner.
- After 1 hour the lock lifts by itself: the next correct password works.
- Unlock email: subject "Unlock your Dinner Dash account", HTML and text, shared mailer layout and `email_style`, one button "Unlock my account", says it was locked after too many failed logins and that it also unlocks by itself after 1 hour.
- Link `GET /users/unlock?unlock_token=...`: valid unlocks and redirects to log in with "Your account is unlocked. You can log in now." Invalid or used: the "Unlock your account" page with "This link is not valid. Request a new one below."
- Page `/users/unlock/new` in the auth card style: email field, "Send link", back to log in. Same message whether the email exists or not. Only locked accounts get an email. Linked from the log in page as "Account locked? Get an unlock link".
- Resetting the password (feature 02) also unlocks the account (Devise does this when email unlock is on).

### Idle timeout (`timeoutable`)
- A signed-in user who makes no request for 30 minutes is signed out on their next request, with the alert "Your session expired. Please log in again."
- A GET goes back to the same page (or to log in if that page needs a login). A form or Turbo request goes to the page it came from. Never a blank 401.
- Users who ticked "Remember me" are not timed out until the remember cookie ends (2 weeks after login).
- Buttons inside a Turbo Frame must still update the whole page when they get this redirect (menu "Add"). Devise's internal `timedout` flash marker is never shown as a message.

### Throttling (`rack-attack`)
- Counted per client IP (the real visitor IP behind kamal-proxy) in `Rails.cache` (Solid Cache in production, shared by all app processes).

| Name | What | Limit |
|---|---|---|
| `logins/ip` | `POST /users/sign_in` | 5 per 20 seconds per IP |
| `logins/email` | `POST /users/sign_in`, by the lowercased email | 5 per minute per email |
| `emails/ip` | `POST /users` (sign up), `/users/password`, `/users/confirmation`, `/users/unlock` | 5 per hour per IP |
| `requests/ip` | every request except `/up` and `/assets` | 300 per 5 minutes per IP |

- Over a limit: status 429 with a `Retry-After` header and a small page in the style of the other error pages: "Too many requests. Please wait a moment and try again."
- A Turbo form (it accepts Turbo Streams) gets a red toast instead, "Too many requests. Please try again in {time}.", and stays on the form with what was typed. (Added during the build: with the static page Turbo reloaded the form and the message was never seen.)

## Tests

- Model: lock after 5 failures, reset on success, lock expiry after 1 hour, `timedout?` after 30 minutes.
- Requests: 5 wrong passwords lock and queue one unlock email; correct password refused while locked with the generic message; works after 1 hour; unlock link valid and invalid; resend for locked, unlocked and unknown emails; password reset unlocks; idle timeout for GET, form and Turbo Stream requests; remember me skips the timeout until 2 weeks; each throttle returns 429 past its limit and not before; `/up` is never throttled.
- Mailer: unlock email subject, recipient, link, both parts.
- System: lock an account, open the unlock email link, log in.
- The full suite keeps passing.

## Acceptance criteria

- [x] The 6th password guess on an account is refused even when correct, until unlock by email or after 1 hour.
- [x] An idle session ends after 30 minutes; a remembered one after 2 weeks.
- [x] Repeated login, sign up and email requests from one IP get a 429 page.
- [x] Existing users, the seeded admin and all earlier features keep working: the full suite passes.
- [x] Documentation: `docs/implementation/15-rate-limiting-and-session-security.md`, `INDEX.md`, `architecture.md`, "Later changes" of doc 02, requirement 02 module list, README.
