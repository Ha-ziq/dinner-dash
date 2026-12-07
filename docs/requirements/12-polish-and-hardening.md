# 12: Polish and hardening

Depends on: 01 to 11.

## Goal

Make the app consistent, safe, and demo ready, and produce the material the developer needs to present it to his lead.

## Scope

In: a full audit and fixes only. No new features.

## Tasks

### 1. UI audit
- Walk every page at 360px, 768px and 1280px. Compare against `docs/ui-guidelines.md`, including the "What we do NOT want" list and the UI checklist. Fix every deviation (spacing, type sizes, colors outside tokens, inconsistent buttons, missing empty or error states, layout shifts).
- Check all flash messages, confirms and button texts for consistent plain copy.
- Check emails again in letter_opener.

### 2. Accessibility pass
- Keyboard only walk through of: sign up, browse, add to cart, checkout, cancel order, admin status change.
- Headings order, labels, `alt` text, focus states, `aria-live` for toasts, contrast of `muted` text.

### 3. Security pass
- Run Brakeman and fix or document each warning.
- Re-check every controller: authentication, authorization (`verify_authorized` where required), record scoping, strong params. Write a short table in the implementation doc: route, who can access, how it is enforced.
- Confirm no secrets in the repo, ENV variables documented.

### 4. Performance pass
- Run through the main pages with Bullet on and fix every N+1.
- Review indexes against actual queries. Review `db/schema.rb` for missing constraints.

### 5. Test pass
- Full suite green. Look for flaky or slow specs and fix them.
- Add system specs for the three main journeys if they are missing: guest to customer order, customer cancels, admin processes an order.

### 6. Code quality pass
- RuboCop clean. Remove dead code, unused files, unused gems, stray comments.
- Check for oversized classes and methods and split them.
- Check that folder structure matches `docs/instructions.md` section 6.

### 7. Seeds and demo data
- `bin/rails db:reset` gives a complete demo: admin, customer, categories, items, and a few orders in different statuses.
- README documents demo logins.

### 8. README
- Final README: what the app is, features, stack, setup, ENV variables, test commands, folder map, demo accounts, screenshots folder placeholder.

### 9. Project walkthrough for the developer
Create `docs/PROJECT_WALKTHROUGH.md` written in simple English. It must contain:
- The app in one paragraph.
- Architecture overview: models, how requests flow (router, controller, model, service, view), a text diagram.
- The three main user flows step by step with the files involved.
- Why each major tool was chosen (Devise, Pundit, Hotwire, Tailwind, RSpec, Active Storage, Pagy) and what the alternative would be.
- The order status rules and how they are enforced.
- How security is handled (auth, authorization, scoping, strong params).
- A 10 minute demo script (what to click, in what order, what to say).
- A list of 20 questions his lead might ask with short honest answers, including weak spots and known limitations.
- Ideas for future work (payments, taxes, reviews, rate limiting, caching).

## Acceptance criteria

- [ ] UI audit, accessibility, security, performance, test and code quality passes done and findings fixed or documented.
- [ ] `bin/rails db:reset` and the README demo logins work.
- [ ] `docs/PROJECT_WALKTHROUGH.md` exists and matches the real code.
- [ ] RuboCop, Brakeman and the full suite are clean.
- [ ] Documentation step done: `docs/implementation/12-polish-and-hardening.md`, `INDEX.md`, `architecture.md`, end-of-task report.
