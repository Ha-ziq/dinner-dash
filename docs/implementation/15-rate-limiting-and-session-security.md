# 15: Rate limiting and session security

Status: done | Date: 2026-12-17 | Branch: set by developer

## 1. What was done

The lead asked for limits on password guessing, request flooding and endless logins. An account now locks after 5 wrong passwords and unlocks by email link or after 1 hour. A login ends after 30 idle minutes, or after 2 weeks with "Remember me". Rack::Attack refuses too many logins, email-sending requests or requests overall from one IP with a 429.

## 2. How it works

1. Browser sends `POST /users/sign_in`. Rack::Attack (middleware, `config/initializers/rack_attack.rb`) runs before the router and adds 1 to counters in `Rails.cache` for this IP and this email. Over a limit it answers 429 at once: a toast (Turbo Stream, `shared/_too_many_requests`) for Turbo forms, else `public/429.html`. Rails never sees the request.
2. Under the limits, Devise's `sessions#create` checks the password. `lockable` adds 1 to `users.failed_attempts`; the 5th sets `locked_at` and queues the unlock email (`deliver_later`). Paranoid mode keeps the message "Email or password is wrong." for every failure.
3. While `locked_at` is under 1 hour old even the right password fails. After that, or after the link `GET /users/unlock?unlock_token=...`, the account opens and a good login resets the counter to 0.
4. Every request of a signed-in user goes through Devise's `timeoutable` Warden hook. It stores the time in the session; if the last request is over 30 minutes old (and no remember cookie is active) it signs the user out and redirects back with "Your session expired. Please log in again."
5. Middleware: code that wraps every request before the router. Rack::Attack sits after the session and IP middleware, so `request.ip` is the visitor's IP behind kamal-proxy.

## 3. Files and database

- Created: `config/initializers/rack_attack.rb` (four throttles, 429 responder), `public/429.html` (same design as 404), `app/views/shared/_too_many_requests.turbo_stream.erb` (429 toast), `app/views/devise/unlocks/new.html.erb`, `app/views/devise/mailer/unlock_instructions.{html,text}.erb`, `docs/requirements/15-...md`.
- Changed: `user.rb` (`:lockable, :timeoutable`), `devise.rb` (lock 5, `:both`, 1 hour, timeout 30 min, `remember_for` 2 weeks, no extension), `devise.en.yml` (timeout, unlock texts, subject), `devise/sessions/new` (unlock link), `shared/_flash` (feature 01/06: skips Devise's `timedout: true` marker, which showed a "true" toast), `menu/index` (feature 05: `menu_results` frame gets `target: "_top"` so a redirect from "Add" updates the whole page).
- Database: `AddLockableToUsers`: `failed_attempts` integer null false default 0, `unlock_token` string (unique index), `locked_at` datetime.
- Gems added: `rack-attack` 6.8.0, approved by the developer: throttles every endpoint from one file.

## 4. Rules and edge cases

- Limits: `logins/ip` 5 per 20 s; `logins/email` 5 per minute (lowercased, any IP); `emails/ip` 5 per hour on sign up, password, confirmation, unlock; `requests/ip` 300 per 5 minutes, except `/up` and `/assets/`.
- Counters use fixed windows, so near a window edge up to about twice a limit can pass. Accepted for these sizes.
- A stranger can lock someone out, but only for 1 hour; the owner gets the email. Password reset also unlocks.
- Unlock request for an unknown or unlocked email: same message, no email.
- Timeout on a GET returns to the page (then log in if needed); on a form or Turbo button, to the page it came from (Devise uses 302; the browser turns the POST into a GET).
- Tests use `:null_store`, so throttles count nothing except in `spec/requests/rack_attack_spec.rb`.

## 5. Decisions and assumptions

- Rack::Attack over Rails 8 `rate_limit`: no Devise controller subclasses; per-email throttle is simple.
- `unlock_strategy :both`; `last_attempt_warning` off (paranoid mode would hide it).
- Remember me kept, capped at 2 weeks, not extended by use. Same 30 minutes for admins.
- Limits live in `rack_attack.rb` and `devise.rb`, the gems' own config files, like `confirm_within`.

## 6. Tests

`spec/models/user_spec.rb`, `spec/requests/users/unlocks_spec.rb`, `.../session_timeout_spec.rb`, `spec/requests/rack_attack_spec.rb`, `spec/mailers/devise_unlock_mailer_spec.rb`, `spec/system/account_lock_spec.rb`, `spec/requests/menu_spec.rb`. Run `bundle exec rspec`. Last run: 607 examples, 0 failures.

## 7. Try it

1. Log in 5 times with a wrong password for `customer@dinnerdash.test`; the 6th try with the right one fails too.
2. Open the unlock email in Letter Opener and click "Unlock my account"; log in.
3. Submit the login form 6 times within 20 seconds: a red toast "Too many requests..." appears.

## 8. Say it to my lead

Three layers now. Rack::Attack limits requests per IP and per email before Rails runs. Devise lockable locks an account after 5 wrong passwords for 1 hour or until the emailed link. Devise timeoutable ends idle sessions after 30 minutes, and remember me ends after 2 weeks.

## Later changes

2026-12-17 (security review, fix A): `emails/email` throttle (3 per hour per address on the four email-sending paths, address stripped and lowercased) so many IPs cannot flood one inbox. `filter_parameters` also hides `customer_name`, `phone`, `address` (both lines), `city`, `postal_code`, `notes` and `user.name`. Production sets `config.hosts = [ENV.fetch("APP_HOST", "example.com")]` and excludes `/up` for kamal-proxy's health check; other hosts get 403. `config/application.rb` no longer loads Action Mailbox, Action Text or Action Cable; the `solid_cable` gem, `config/cable.yml`, `db/cable_schema.rb` and the production `cable` database entry are gone (the old `dinner_dash_production_cable` database is unused). Specs: `spec/requests/rack_attack_spec.rb`, `spec/config/filter_parameters_spec.rb`.

2026-12-17 (security review, fix B): `config/initializers/content_security_policy.rb` sends `Content-Security-Policy-Report-Only`: `default-src`, `script-src`, `style-src`, `font-src`, `connect-src` and `base-uri`/`form-action` are `'self'`, `img-src 'self' blob:` (admin image preview), `object-src 'none'`, `frame-ancestors 'none'`. Scripts and styles also accept a random per-response nonce (`SecureRandom.base64(16)`), which `javascript_importmap_tags` and Turbo's progress bar read from `csp_meta_tag`. The dashboard bar became an SVG `rect` width so no view needs a `style` attribute. `public/429.html` has an inline `<style>`, so the Rack::Attack responder sends its own policy (`default-src 'none'; style-src 'unsafe-inline'; ...`) and Rails adds none. Checked in a browser: every page type, Turbo visits with the progress bar, the image preview and the confirm dialog gave no violations, and an injected inline script and style were reported. Enforcing is a later one-line change (`content_security_policy_report_only = false`) once production shows no violations. Specs: `spec/requests/content_security_policy_spec.rb`, `spec/requests/rack_attack_spec.rb`, `spec/requests/admin/dashboard_spec.rb`.

2026-12-17 (fix B, later the same day): the Content Security Policy is enforced (`content_security_policy_report_only = false`, header `Content-Security-Policy`) at the developer's request, instead of waiting for production reports. A browser check with blocking on found every page type, Turbo visits with the progress bar, the image preview, toasts and the confirm dialog working with no violations, and an injected inline script and style were blocked. Rails' own `/up` page loses its inline green background under the policy; kamal-proxy only reads its 200 status. To try a policy change safely, set the flag back to true for a while.
