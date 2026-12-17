# 10: Order emails

Status: done | Date: 2026-12-10 | Branch: set by developer

## 1. What was done

Customers now get an email when they place an order and when it becomes preparing, completed or cancelled. Each email has HTML and plain text versions with the order number, delivery address or pickup note, items, totals and a "View your order" link. Development shows emails in Letter Opener; production (and development when SMTP variables are set) sends real email through Gmail SMTP to any inbox.

## 2. How it works

1. Customer posts the checkout form. `CheckoutsController#create` calls `Orders::PlaceOrder`.
2. `PlaceOrder` saves the order inside its transaction. After the transaction commits it calls `Orders::SendEmail.call(:confirmation, order)`.
3. `SendEmail` runs `OrderMailer.confirmation(order).deliver_later`. deliver_later puts a job in the queue instead of sending now. The job stores only the order's GlobalID (its id), so the job loads a fresh order.
4. The job runner (async in development, Solid Queue in production) runs `OrderMailer#confirmation`. It renders `order_mailer/confirmation.html.erb` and `.text.erb` inside `layouts/mailer`.
5. Action Mailer hands the email to the delivery method: Letter Opener (browser tab), `:test` (array in specs) or `:smtp` (Gmail, which delivers it to the customer's inbox).
6. Status changes go through `Orders::ChangeStatus`. After `with_lock` commits it calls `SendEmail.call(:status_changed, order, to, changed_by)`, where changed_by is "restaurant" for admins and "customer" otherwise.
7. If queueing raises, `SendEmail` logs the error with the order id and returns false. The order is already saved and stays saved.

## 3. Files and database

- Created: `app/mailers/order_mailer.rb` (`confirmation(order)`, `status_changed(order, status, changed_by)`), `app/services/orders/send_email.rb` (queues one email, logs failures).
- Created: `app/helpers/mailer_helper.rb` (`email_style(name)`, palette inline styles), `app/helpers/order_mailer_helper.rb` (status message, pickup note).
- Created: `app/views/order_mailer/` (`confirmation`, `status_changed`, shared `_details`, each HTML and text), `spec/mailers/previews/order_mailer_preview.rb` (six previews).
- Changed: `layouts/mailer.html.erb`, `.text.erb` (600px card, restaurant name, footer); `application_mailer.rb` (`helper :mailer`); Devise reset email (feature 02) uses the layout card instead of its own.
- Changed: `app/services/orders/place_order.rb`, `change_status.rb` (features 07, 08) : send the email after commit.
- Changed: `app/helpers/orders_helper.rb` (feature 08) : new `order_address_lines`, reused by `order_address`.
- Changed: `config/application.rb` (SMTP settings from ENV), `environments/development.rb` (SMTP when `SMTP_USERNAME` set, else Letter Opener), `test.rb` (`:test` job adapter), `production.rb` (`:smtp`, host from `APP_HOST`/`APP_PROTOCOL`), `initializers/dinner_dash.rb` (`MAILER_FROM`).
- Database: None. Gems added: `dotenv` (development) loads the git-ignored `.env`; template `.env.example`. SMTP itself is built into Action Mailer.

## 4. Rules and edge cases

- Failed checkout or status change, or a rolled-back transaction: no email is queued.
- Mailer or queue error: logged as `[Orders::SendEmail] ... order N not queued`, order still saved. An SMTP error inside the job fails only the job.
- Customer cancels: "You cancelled this order." Admin cancels: "The restaurant cancelled this order."
- Order changes again before the job runs: each email keeps the status it was sent for (status is an argument).
- Pickup: shows "Collect your order from Dinner Dash." and a "Free" delivery fee. Customer text is HTML-escaped in the HTML part.
- Emails go only to the order's own user (`order.user.email`). Logs never include the email address.

## 5. Decisions and assumptions

- `status_changed` takes `status` and `changed_by` besides the order: there is no "cancelled by" column, and it keeps each email accurate.
- `Orders::SendEmail` rescues `StandardError` on purpose: no mail problem may break an order. Gmail SMTP via ENV, chosen by the developer; no new gem.

## 6. Tests

`spec/mailers/order_mailer_spec.rb`, `spec/services/orders/send_email_spec.rb`, plus email cases in `place_order_spec.rb` and `change_status_spec.rb`. Run `bundle exec rspec`. Last full run: `476 examples, 0 failures`.

## 7. Try it

1. Run `bin/dev`, log in as the sample customer, place an order: a Letter Opener tab shows the confirmation.
2. As admin, mark it preparing, then completed: one email each. Cancel another order as the customer: "You cancelled this order." All versions: `/rails/mailers/order_mailer`.

## 8. Say it to my lead

The order services send the emails, not model callbacks, and only after the database transaction commits. Emails go through `deliver_later`, so a background job builds them from the order id and the customer never waits. A shared `Orders::SendEmail` logs any mail error so an order can never fail because of email. Locally we see emails in Letter Opener; in production Action Mailer sends them through Gmail SMTP, which reaches any inbox.

## Later changes
2026-12-10: Real Gmail delivery confirmed by the developer. The home Wi-Fi blocks SMTP ports (`Net::OpenTimeout` in the log); it works over a mobile hotspot. No code change.
2026-12-10: Added the dotenv gem, `.env` (git ignored) and `.env.example`, so the SMTP login persists locally. Config treats empty values as not set.
2026-12-11: Feature 14 queues Devise emails (confirmation, password reset) with `deliver_later` too (`User#send_devise_notification`) and adds the confirmation email to the shared layout. Order emails only ever go to confirmed users.
2026-12-16: Both services now queue their email inside `ActiveRecord.after_all_transactions_commit`. Before, the email was queued right after the service's own transaction, which is only "after commit" when no outer transaction is open: inside one, a rollback would still have sent the email, and `enqueue_after_transaction_commit` is `false` under Rails 8.1 defaults (checked). The block runs at once when no transaction is open, after the outermost commit otherwise, and never on rollback. It stays in the services, not an `after_commit` callback, because only the service knows the actor (`changed_by`) and a model callback would also email for console or seed changes. New specs (outer rollback, outer commit) in `place_order_spec.rb` and `change_status_spec.rb`; both fail against the old code. `534 examples, 0 failures`.

2026-12-17 (security review): SMTP uses `enable_starttls: true` instead of `enable_starttls_auto: true`. The mail gem turns it into STARTTLS `:always`: the connection must switch to TLS before the login, or delivery stops with an error. With `:auto`, an attacker on the network who removed STARTTLS from the server's reply would have received the Gmail address and App Password in plain text. net-smtp 0.5.2 already verifies the server certificate (`tls_verify: true`). Port 587 only; a provider on port 465 would need `tls: true` instead. Spec: `spec/config/smtp_settings_spec.rb`.
