# 08: Customer orders

Depends on: 07.

## Goal

Customers can see their order history, open any of their orders, follow its status, and cancel while it is still "ordered". This feature also builds the order status rules that the admin uses in 09.

## Scope

In: order history page, richer order page with status timeline, cancel, the status transition rules and `Orders::ChangeStatus` service, OrderPolicy.
Out: admin screens (09), emails (10).

## Status rules (single source of truth)

Allowed transitions, defined once in the `Order` model as a constant and used everywhere:

```
ordered   -> preparing, cancelled
preparing -> completed, cancelled
completed -> (none)
cancelled -> (none)
```

- `Order#can_transition_to?(status)` and `Order#next_statuses`.
- Service `Orders::ChangeStatus.call(order:, to:, actor:)` returns a result (`success?`, `order`, `error`). It checks the transition and the actor's right to do it, sets the status and the matching timestamp (`preparing_at`, `completed_at`, `cancelled_at`), all in a transaction. Invalid transitions fail with a clear error and change nothing.
- Who may do what: a customer may only move their own order from `ordered` to `cancelled`. An admin may perform any allowed transition.

## Policies

`OrderPolicy`:
- `index?`, `show?`: customer for own orders, admin for any.
- `cancel?`: customer only if it is their order and status is `ordered`, admin if the transition is allowed.
- `Scope`: customers see only their orders, admins see all.

## Routes

```
resources :orders, only: [:index, :show] do
  resource :cancellation, only: :create, module: :orders
end
```

Since 2026-12-17 (lead's request): cancelling is `POST /orders/:order_id/cancellation` in `Orders::CancellationsController#create`. Before, it was a `patch :cancel` member route.

## Pages

### Order history (`/orders`)
- Login required. Newest first, paginated (10 per page). Each row: order number, date, number of items, total, status badge, link to the order. Empty state: "You have no orders yet." with a "Browse the menu" button.
- Enable the "My orders" link in the account dropdown.

### Order page (`/orders/:id`)
- Everything from 07 plus a status timeline: Ordered (placed_at), Preparing, Completed or Cancelled with their timestamps, current step highlighted. Status text must not rely on color alone.
- "Cancel order" button, visible only when the policy allows, with confirm text "Cancel this order? This cannot be undone."
- After cancelling: redirect to the order page with notice "Your order is cancelled."
- When the order is not cancellable, show a short line explaining why ("This order is already being prepared. Please contact the restaurant to cancel.").
- Orders of other users: 404.

## Tests

- Model: transition table (every pair allowed and denied), `next_statuses`.
- Service: every valid and invalid transition, timestamps set, actor rules, no change on failure.
- Policy: every role and status combination.
- Request: index scoping (customer only sees own), show scoping (404 for others), cancel allowed and denied cases, guests redirected to login.
- System: place order then cancel it from the order page.

## Acceptance criteria

- [ ] Customers see only their own orders and can cancel only while `ordered`.
- [ ] All status changes go through `Orders::ChangeStatus` and the transition table.
- [ ] Timeline and badges are clear and accessible.
- [ ] Documentation step done: `docs/implementation/08-customer-orders.md`, `INDEX.md`, `architecture.md`, end-of-task report.
