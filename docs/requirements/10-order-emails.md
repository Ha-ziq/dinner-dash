# 10: Order emails

Depends on: 07, 08, 09.

## Goal

Customers get an email when their order is placed and when its status changes.

## Scope

In: `OrderMailer` with HTML and text templates, sending from the services, mailer previews, config for hosts and sender.
Out: marketing email, email for admins, SMS.

## Emails

| Method | When | To | Subject |
|---|---|---|---|
| `confirmation(order)` | right after an order is placed | order's user | "Your order {order_number} is placed" |
| `status_changed(order)` | status becomes preparing, completed or cancelled | order's user | "Order {order_number}: {status text}" |

Status text in the subject: keep it simple and use only "being prepared", "completed" or "cancelled".

Content (both emails): restaurant name, order number, fulfillment type and address or pickup note, item list with quantities and line totals, subtotal, delivery fee, total, and a link to the order page. The cancelled email says who cancelled in simple words ("You cancelled this order" or "The restaurant cancelled this order").

## Backend rules

- Send from the services, not from model callbacks: `Orders::PlaceOrder` sends the confirmation after the transaction commits, `Orders::ChangeStatus` sends the status email after the transaction commits. This includes a customer cancelling their own order (they get the "cancelled" email). Never send two emails for one change.
- Use `deliver_later`. The email is built from the order id, not from a stale object.
- A mail failure must never roll back or break an order. Log the error with `Rails.logger` and continue.
- `default from` uses `Rails.configuration.x.dinner_dash.mailer_from`. Set `default_url_options` host per environment (development: localhost with port, test: example.com, production: from ENV `APP_HOST`, documented in architecture.md).
- Use the mailer layout with the palette from the UI guidelines. Single column, max 600px, inline CSS, system font. Always provide a text version.

## Tests

- Mailer specs: recipient, from, subject, body contains order number, items, totals, link. Text and HTML parts exist.
- Service specs: placing an order enqueues exactly one confirmation, each status change enqueues exactly one status email, failed changes enqueue nothing, a failing mailer does not break the order.
- Mailer previews in `spec/mailers/previews` for each email so they can be viewed in the browser at `/rails/mailers`.

## Acceptance criteria

- [ ] Placing, preparing, completing and cancelling an order each send one correct email, visible in letter_opener in development.
- [ ] Emails look clean, match the palette, and read well as plain text.
- [ ] Email problems never affect order processing.
- [ ] Documentation step done: `docs/implementation/10-order-emails.md`, `INDEX.md`, `architecture.md`, end-of-task report.
