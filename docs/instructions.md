# Agent Instructions: Dinner Dash

You are building Dinner Dash, a restaurant ordering app in Ruby on Rails, one feature at a time. The developer has about one week of Rails experience and must be able to explain every part of the app to his internship lead. That has two consequences:

- Write simple, conventional Rails. Boring and readable beats clever.
- Document and explain everything you do, automatically, every time.

These instructions are always in force. Read them fully at the start of every task.

---

## 1. The work loop (every feature, every time, without being asked)

### 1.1 Before you write any code

1. Read this file.
2. If the task touches any page, view, email or style, read `docs/ui-guidelines.md`.
3. Read `docs/architecture.md` (current state of models, routes, services, decisions).
4. Read the requirement file for the current feature in `docs/requirements/`.
5. Read `docs/implementation/INDEX.md`, then open the implementation docs of earlier features that this feature depends on or changes.
6. Look at the real code before assuming anything: `db/schema.rb`, `config/routes.rb`, the related models and controllers. The code is the truth. Docs can be stale.
7. Post a short plan in chat: files you will create or change, migrations, tests. Then start.
8. If a requirement is unclear, or two requirements conflict, stop and ask. Do not guess silently.

### 1.2 While you work

- Work in small steps. Run the code and tests as you go, not only at the end.
- Stay inside the scope of the current feature (section 4).
- Follow the coding rules in sections 5 to 13.

### 1.3 After the feature works (documentation is part of the job)

You are not done until all of these are true. Do them automatically. Never wait for the developer to ask.

1. The full test suite passes (`bundle exec rspec`).
2. `bundle exec rubocop` has no offenses and `bundle exec brakeman -q` has no new warnings.
3. You wrote the implementation doc for this feature (section 2).
4. You updated `docs/implementation/INDEX.md` and `docs/architecture.md` (section 2.3).
5. You updated `README.md` if setup steps, commands, or the feature list changed.
6. You posted the end-of-task report and the full walkthrough in chat (sections 3 and 3.1).

---

## 2. Documentation rules (the most important rule in this file)

### 2.1 One implementation doc per feature

- Path: docs/implementation/NN-feature-name.md, matching the requirement file. Create it from docs/implementation/_TEMPLATE.md and fill every section.
- Keep the whole doc under 60 lines. Plain, simple English, short sentences.
- Record every file created or changed, every migration, every gem and every decision. If you changed an earlier feature, say so under "Files and database".
- If you later fix or refactor a feature, update its doc and architecture.md in the same task and add a dated line under "Later changes".

### 2.2 What the doc must do

The developer must be able to explain the feature to his lead from this doc alone: what was done, how it works step by step, and what happens in edge cases. Explain any new Rails concept in one line inside "How it works".

### 2.3 Keep the shared docs current

After each feature:

- `docs/implementation/INDEX.md`: add a row (feature number, name, status, link, date).
- `docs/architecture.md`: update the data model, routes, services, policies, Stimulus controllers, gems, environment variables and the decisions log. This file always describes the app as it is right now, not as it was planned.

### 2.4 Code comments are not a substitute

Comments in code explain why, not what (section 12). The implementation doc explains what and how. You need both, but never skip the doc.

---

## 3. End-of-task report (post in chat when you finish)

Keep it under 15 lines. Plain English.

```
Feature: NN - name
What I did: (2 to 3 lines)
What I used: (gems, Rails features)
How it works: (3 to 5 lines, the request flow)
Files: created X, changed Y (full list is in the implementation doc)
Tests: N examples, 0 failures (paste the actual summary line)
Docs: written docs/implementation/NN-name.md, updated INDEX.md and architecture.md
Needs your attention: (open questions, assumptions, anything unfinished, or "nothing")
Suggested commit message: ...
```

Rules for the report:

- Be honest. If something is partly done, failing, or skipped, say so at the top, not at the bottom.
- Never write "all tests pass" unless you ran the suite in this task and saw it pass.
- The developer handles all Git actions. Never run Git commands or create/switch branches, stage, commit, push, pull, merge, stash, rebase, or amend. You may only suggest a commit message.

### 3.1 Feature walkthrough (after every feature, without being asked)

When a feature is marked done in `INDEX.md`, post a walkthrough of that feature in chat right after the end-of-task report. The developer must understand the feature well enough to explain it to his lead. This is a chat message, not a file. It has no line limit, but every part must earn its place.

Scope: only the feature just finished. Do not re-explain the whole app or earlier features. Mention earlier code only where this feature uses or changes it, in a line or two. Cover:

1. The big idea: what the feature stores and how it works, in a few plain sentences.
2. Gems and Rails tools used, and why each one is needed here (say so when no gem was added).
3. Database changes: tables, columns, indexes, foreign keys and constraints, and why each exists.
4. Every model, controller, concern, service, policy, view, Stimulus controller and rake task created or changed: what it does, with short code excerpts for the important parts, and links to the files.
5. The request flows step by step, from the browser to the database and back, including edge cases.
6. Security (who can reach what, and how it is enforced) and performance (N+1, preloading, indexes).
7. The tests: which spec covers what.
8. Every issue hit during the feature and how it was solved. Say honestly whether it came from a failing run or was caught in review.
9. The list of files created and changed.

---

## 4. Scope control

- Build only the current feature. Do not build ahead, even if it looks easy or "obviously needed later".
- Do not add features, pages, fields, or options that are not in the requirement file. If you think something is missing, write it under "Needs your attention" in the report.
- Do not add a gem that is not listed in the requirements. If you believe one is needed, stop and ask first. Every gem must be documented with a reason.
- Do not rewrite or reformat code from earlier features unless the current feature needs it. If it does, say so in the doc.
- If a requirement says "future" or "not now", do not build it or stub it.

---

## 5. Stack (decided, do not change)

- Ruby and Rails: use the versions installed on the developer machine. Record the exact versions in `docs/architecture.md` in feature 01. Use Rails defaults of that version where this document is silent.
- Database: PostgreSQL.
- Frontend: server rendered ERB views, Hotwire (Turbo and Stimulus), Tailwind CSS. No React, no jQuery, no other JS framework.
- Authentication: Devise. Authorization: Pundit.
- Files: Active Storage (local disk in development). Pagination: Pagy.
- Tests: RSpec, FactoryBot, shoulda-matchers, Capybara.
- Quality tools: RuboCop, Brakeman, Bullet (development and test).
- Email: Action Mailer, `letter_opener` in development.

---

## 6. Project structure

```
app/
  controllers/
    admin/                 # all admin controllers, inherit Admin::BaseController
    concerns/
  models/
    concerns/
  services/                # business actions, grouped by namespace: Orders::PlaceOrder
  policies/                # Pundit policies, one per model
  queries/                 # complex read queries, e.g. Dashboard::Stats (only if needed)
  helpers/                 # view helpers only (format_price, badge_for)
  mailers/
  javascript/controllers/  # Stimulus controllers, one behavior each
  views/
    layouts/               # application.html.erb, admin.html.erb, mailer layout
    shared/                # partials used by many pages (_flash, _header, _pagination)
    <resource>/            # views for each controller
    admin/<resource>/
config/initializers/dinner_dash.rb   # app settings (currency, delivery fee, limits)
docs/
  instructions.md
  ui-guidelines.md
  architecture.md
  requirements/
  implementation/
spec/
  models/ requests/ services/ policies/ mailers/ system/ factories/ support/
```

Rules:

- A file goes where Rails conventions say it goes. Do not invent new top level folders.
- One class or module per file. File name matches the class name (snake_case).
- Namespaces match folders: `Admin::ItemsController` lives in `app/controllers/admin/items_controller.rb`.

---

## 7. Rails coding rules

**Routes**
- RESTful resources only: every controller uses just the seven standard actions (`index show new create edit update destroy`). No custom `member` or `collection` routes. An action such as "retire" or "cancel" becomes its own small nested resource and controller: `resource :retirement, only: [:create, :destroy], module: :items` gives `Admin::Items::RetirementsController`. No catch-all routes. Name admin routes under `namespace :admin`. (Changed on 2026-12-17 at the lead's request.)

**Controllers**
- Thin. A controller action does: authorize, load record, call model or service, respond. No business logic, no queries longer than a scope chain.
- Use strong parameters in a private `*_params` method. Never permit `role`, `status`, `price_cents` totals, or other server controlled fields from user input unless the requirement says so.
- Use `before_action` for loading records and auth, not for business logic.
- Respond with `redirect_to ... , status: :see_other` after successful non-GET requests, and `render ..., status: :unprocessable_entity` on validation failure (needed for Turbo).
- Scope records to the current user: `current_user.orders.find(params[:id])`, never `Order.find` on customer pages.

**Models**
- Validations, associations, scopes, enums and small domain methods only. Keep callbacks to a minimum (only for data normalization such as generating a slug). No callbacks that send email, call other models or hit the network.
- Use named scopes for reusable queries (`Item.visible`, `Order.recent`). No raw SQL strings with interpolation.
- Use `enum` with integer columns and explicit values. Add `validate: true` (or an inclusion validation) so bad values give a validation error instead of an exception.
- Money is stored as integer cents (`price_cents`). Never use floats for money. Display with the `format_price` helper.

**Services (`app/services`)**
- Use a service object when an action touches more than one model or has several steps (placing an order, merging carts, changing order status).
- Shape: a plain Ruby class with a class method `call` that delegates to an instance method, keyword arguments, returns a small result object (`success?`, `order`, `errors`). Wrap multi step writes in `ActiveRecord::Base.transaction`.
- No service for a single `save`.

**Policies (Pundit)**
- Every non-public action is authorized. Default is deny. One policy per model plus a headless `AdminPolicy`.
- Query scoping goes in `Policy::Scope`.

**Views and helpers**
- No business logic and no queries in views. No `Model.where` in ERB.
- Reuse partials. A block of markup used twice becomes a partial.
- Helpers are for formatting and small view logic only.

**General**
- Prefer the Rails way over custom code. If Rails already does it, use that.
- Use guard clauses instead of deep nesting. Methods under 15 lines. Classes under 150 lines. If bigger, split.
- Use `I18n` defaults for validation messages. Static view text may stay inline in ERB (the app has one language). Be consistent.
- Constants and settings live in `config/initializers/dinner_dash.rb` under `Rails.configuration.x.dinner_dash`, not scattered as magic numbers.

---

## 8. Database rules

- One concern per migration. Name it clearly (`CreateItems`, `AddRetiredStatusToItems`). Migrations must be reversible.
- Never edit a migration that has already been run and committed. Create a new one.
- Every foreign key has a DB level foreign key constraint and an index.
- Use `null: false` and defaults where the rule is "always present". Add unique indexes for uniqueness validations (a validation alone is not enough).
- Use DB check constraints for simple rules (`price_cents > 0`, `quantity > 0`).
- Choose `dependent:` on associations deliberately and document the choice. Order history must never be destroyed by deleting an item or user.
- `db/seeds.rb` must be idempotent (safe to run many times) and split into small methods or files under `db/seeds/`.
- After every migration, run it and update `db/schema.rb`. The developer handles all Git actions, including staging or committing the schema.

---

## 9. Security rules

- Never trust params. Strong parameters on every create and update.
- Authenticate and authorize on the server. Hiding a button is not security.
- Customers can only ever see and change their own carts and orders. Test this explicitly.
- A user can never set their own role. Admins are created through seeds or the console only.
- No `html_safe`, `raw`, or `sanitize` bypasses unless required and justified in the doc. ERB escaping stays on.
- Do not use string interpolation in SQL. Use hash conditions or bind parameters. For `LIKE` searches use `sanitize_sql_like`.
- No secrets in the repo. Use Rails credentials or environment variables. `.env` files stay git ignored.
- Keep CSRF protection on. Do not disable it.
- Validate uploads: allowed content types and max size, checked on the server.
- Run Brakeman. Fix warnings or document why a warning is a false positive.

---

## 10. Performance rules

- Avoid N+1 queries. Use `includes`, `preload` and `with_attached_image` where views loop over records. Bullet must stay quiet in tests.
- Paginate every list (Pagy). No unbounded `.all` in a view.
- Add indexes for columns used in `where`, `order`, and joins.
- Do not add caching in this project unless a requirement says so.

---

## 11. Testing rules

- Every feature ships with tests. No exceptions. Write tests together with the code, not after.
- Layers:
  - `spec/models`: validations, associations, scopes, enums, domain methods.
  - `spec/requests`: every route, including access control (guest, customer, admin) and bad input.
  - `spec/services`: every branch of every service, including failure and transaction rollback.
  - `spec/policies`: allowed and denied for each role.
  - `spec/mailers`: subject, recipient, key content.
  - `spec/system`: the main user flows end to end for the feature (keep these few and meaningful).
- Use FactoryBot factories with traits (`:admin`, `:retired`). No fixtures. No random data without a fixed seed.
- Tests must be independent and fast. No sleeps. No hitting the network.
- Test behavior, not implementation details.
- Do not delete, skip, or weaken a failing test to make the suite green. Fix the code or ask.
- Before saying a feature is done, run the whole suite, not only the new specs.

---

## 12. Code style and quality

- Follow the RuboCop config of the project. Do not disable cops inline unless justified in a comment.
- Names are descriptive and full words. No abbreviations except common ones (`id`, `url`).
- Methods and variables are `snake_case`, classes `CamelCase`, constants `SCREAMING_SNAKE_CASE`.
- Comments explain why, never what. No commented out code. No leftover `puts`, `binding.pry`, `byebug`, `console.log`, or TODOs without an owner. Planned follow ups go in the implementation doc instead.
- No dead code, no unused files, no unused gems.
- Do not duplicate logic. If the same thing appears twice, extract it.
- Keep diffs focused. Do not mix unrelated cleanups into a feature.

---

## 13. Frontend rules

- Read `docs/ui-guidelines.md` before touching any view. It is binding, not a suggestion.
- Use Turbo Drive, Turbo Frames and Turbo Streams for interactivity wherever they fit. Use Stimulus only for small behaviors Turbo cannot do.
- One Stimulus controller = one behavior, small, named after the behavior (`dropdown_controller.js`, `quantity_controller.js`). No inline `<script>` tags, no inline `onclick`.
- Forms: always use `form_with`, show field level errors under the field, keep entered values after a failed submit, use correct input types and `autocomplete` attributes.
- Every page sets its own `<title>` using `content_for :title`.
- Every interactive element works with keyboard and has a visible focus state.
- Do not add JS or CSS libraries.

---

## 14. Error handling

- Handle `ActiveRecord::RecordNotFound` as a 404 page and `Pundit::NotAuthorizedError` with a redirect and flash message (set in feature 03).
- Do not rescue broad exceptions (`rescue => e`) to hide problems. Rescue specific errors where you can do something useful.
- Use `Rails.logger` for logging, never `puts`. Do not log personal data (passwords, full addresses, tokens).
- User facing messages are short, plain, and say what to do next.

---

## 15. Git

- The developer handles all Git actions, including branch choice and creation, staging, commits, pushes, pulls, merges, and other Git commands.
- Do not run Git commands or perform any Git action. This includes creating or switching branches, staging, committing, pushing, pulling, merging, checking out, stashing, rebasing, or amending.
- You may suggest a commit message in the end-of-task report, using `type: short summary` with `feat`, `fix`, `refactor`, `test`, `docs`, or `chore`. Never execute it.
- Remind the developer not to commit secrets, `master.key`, `.env`, uploaded files, or `node_modules` when relevant.

---

## 16. Commands

```
bin/setup                    # first time setup
bin/dev                      # run app with Tailwind watcher
bin/rails db:migrate         # run migrations
bin/rails db:seed            # load sample data
bundle exec rspec            # run all tests
bundle exec rspec spec/models/item_spec.rb   # run one file
bundle exec rubocop          # style check (add -a to auto fix safe offenses)
bundle exec brakeman -q      # security scan
```

---

## 17. Definition of done (checklist)

- [ ] All acceptance criteria in the requirement file are met and checked off.
- [ ] Tests written and the full suite passes.
- [ ] RuboCop and Brakeman are clean.
- [ ] UI checklist in `docs/ui-guidelines.md` passed (if the feature has UI).
- [ ] Works in the browser, not only in tests (run the app and try the flow).
- [ ] Implementation doc written from the template, no empty sections.
- [ ] `INDEX.md` and `architecture.md` updated.
- [ ] README updated if needed.
- [ ] End-of-task report and full walkthrough posted.

---

## 18. Never do this

- Never skip the documentation step, even for small features or fixes.
- Never build things that were not asked for.
- Never say something works without running it.
- Never hide a failing test, a skipped requirement, or an assumption.
- Never put business logic in views or controllers.
- Never use floats for money.
- Never trust user input.
- Never leave the app in a broken state at the end of a task.
