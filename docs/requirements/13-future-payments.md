# 13: Payments (FUTURE, do not build)

Status: NOT PART OF VERSION 1. The agent must not build, stub, or add columns for anything in this file until the developer says "start feature 13". If the developer does start it, he will confirm which phase.

This file exists so the design stays ready for payments and nobody makes choices that block it.

## Design notes that apply now

- Order totals are already stored in cents and computed on the server. Keep it that way.
- Order status is about fulfillment only. Payment will be a separate field so the two do not get mixed.

## Phase A: manual payment tracking (simple)

- Add `payment_status` to orders (`unpaid`, `paid`, `refunded`, default `unpaid`) with `paid_at`.
- Admin button "Mark as paid" on the order page. Shown on the customer order page and in emails.
- No money moves in the app.

## Phase B: Stripe test mode

- Use Stripe Checkout (hosted page). The app never sees or stores card numbers.
- A `payments` table (order_id, provider, provider_reference, amount_cents, currency, status, timestamps).
- Create the Checkout Session on the server from the order total, never from browser input.
- Confirm payment only from a verified webhook (signature check), idempotent so a repeated webhook does nothing twice.
- Keys in Rails credentials. Test mode only.
- Decide with the developer when to charge: before the restaurant starts preparing, or on completion.
- Tests with stubbed Stripe calls. No real network calls in the suite.

## Other later ideas (not planned)

Taxes, coupons, reorder button, reviews, rate limiting, email confirmation on sign up, admin user management.
