# 09: Admin order management

Depends on: 03, 08.

## Goal

Admins can see all orders, filter and search them, open one, and move it through the allowed statuses.

## Scope

In: admin order list and detail pages, status change actions with Turbo, filters and search.
Out: editing order contents, refunds, emails (10), dashboard numbers (11).

## Routes

```
namespace :admin do
  resources :orders, only: [:index, :show] do
    resource :status, only: :update, module: :orders
  end
end
```

Since 2026-12-17 (lead's request): a status change is `PATCH /admin/orders/:order_id/status` in `Admin::Orders::StatusesController#update`. Before, it was a `patch :update_status` member route.

## Backend

- `Admin::OrdersController` inherits `Admin::BaseController`. Always `authorize` and use `policy_scope(Order)`.
- Index params: `status` (one status or none for all), `q` (search), `page`.
  - Search matches order number, customer name, and the user's email, case insensitive, sanitized with `sanitize_sql_like`, max 60 chars.
  - Default sort: newest first. Pagination 20 per page. Eager load `user` and use counts that do not cause N+1 (for item count use a grouped count or `counter`-free query, no per row query).
- Status update (`Admin::Orders::StatusesController#update`, before 2026-12-17 `update_status`) param `status`: calls `Orders::ChangeStatus` with `actor: current_user`. Invalid transition or unknown status returns an alert and changes nothing (never raise a 500 on bad input).
- Respond with a Turbo Stream that replaces the status badge and action buttons on the show page (and the row on the index when the change comes from there), plus a toast. HTML fallback redirects back.

## Pages

### Index (`/admin/orders`)
- Status tabs with counts: All, Ordered, Preparing, Completed, Cancelled. Active tab marked. Counts come from a single grouped query.
- Search box (debounced, in a Turbo Frame like the menu).
- Dense table: order number (link), placed time, customer name, fulfillment (Delivery or Pickup), item count, total, status badge, quick action button for the next sensible step ("Start preparing" for ordered, "Mark completed" for preparing).
- Orders waiting in `ordered` status are visually the most prominent (for example a small marker next to the badge, not a loud color).
- Empty state per tab.

### Show (`/admin/orders/:id`)
- Header: order number, status badge, placed time.
- Customer block: name, email, phone. Fulfillment block: delivery address or "Pickup". Notes (shown clearly if present).
- Items table with quantities, unit prices, line totals, and totals summary.
- Status timeline (same component as in 08).
- Action buttons only for allowed next statuses: "Start preparing", "Mark completed", "Cancel order" (danger outline, confirm step "Cancel this order? The customer will be notified.").
- Link back to the list keeping the previous filters.

## Tests

- Request: access control for all three roles, filters, tab counts, search (including special characters), pagination, every valid and invalid status change, unknown status value, order not found.
- Policy: `OrderPolicy` admin cases.
- System: admin moves an order from ordered to completed, and cancels another.
- No N+1 on the index (Bullet).

## Acceptance criteria

- [ ] Admin can find any order and move it through the allowed statuses only.
- [ ] Customers and guests cannot reach any admin order URL.
- [ ] Turbo updates happen without full reloads and the UI always shows the real status.
- [ ] Passes the UI checklist (dense admin style).
- [ ] Documentation step done: `docs/implementation/09-admin-order-management.md`, `INDEX.md`, `architecture.md`, end-of-task report.
