# 01: Project setup

Depends on: nothing. This is the first feature.

## Goal

A running Rails app with all tooling, settings, a base layout styled to the UI guidelines, and a passing (small) test suite. No business features yet.

## Scope

In: app generation, gems, test setup, linting, settings file, base layout, flash messages, placeholder home page, README, CI check.
Out: models, auth, any real page.

## Steps

### 1. Generate the app

- Ask the developer to run `ruby -v`, `rails -v`, `psql --version`, and to confirm the folder name and that this repo already contains `docs/` and `.github/` (do not delete them).
- Generate with PostgreSQL and Tailwind, skipping the default test framework since we use RSpec. Example: `rails new dinner_dash -d postgresql --css=tailwind -T` (adjust flags to the installed version). Run it so the existing `docs/` and `.github/` folders are kept.
- Record Ruby, Rails and PostgreSQL versions in `docs/architecture.md`.

### 2. Gems

Add and configure. Document each one in architecture.md with the reason.

| Gem | Group | Purpose |
|---|---|---|
| devise | default | authentication (used in 02) |
| pundit | default | authorization (used in 03) |
| pagy | default | pagination |
| image_processing | default | Active Storage image variants (needs libvips, document the install step for the OS) |
| rspec-rails | dev, test | tests |
| factory_bot_rails | dev, test | test data |
| faker | dev, test | sample data in seeds and factories |
| shoulda-matchers | test | model matchers |
| capybara | test | system specs |
| bullet | dev, test | N+1 detection |
| letter_opener | development | open emails in the browser |
| rubocop and the Rails omakase config (or rubocop-rails) | dev | style |
| brakeman | dev | security scan |

Do not add any other gem.

### 3. Test setup

- `rails generate rspec:install`. Configure `spec/rails_helper.rb`: FactoryBot syntax methods, shoulda-matchers config, Devise test helpers (added in 02), Bullet raising in test, `spec/support/` autoloaded.
- Add one trivial smoke request spec (home page returns 200) so the suite runs green.
- If the Rails generated CI workflow runs the default test command, change it to run `bundle exec rspec`, RuboCop and Brakeman.

### 4. App settings

Create `config/initializers/dinner_dash.rb` using `Rails.configuration.x.dinner_dash`:

| Setting | Default |
|---|---|
| `restaurant_name` | "Dinner Dash" |
| `currency_symbol` | "$" |
| `delivery_fee_cents` | 300 |
| `max_quantity_per_line` | 20 |
| `max_cart_lines` | 30 |
| `mailer_from` | "orders@dinnerdash.example" |

### 5. Helpers

- `UiHelper#format_price(cents)` returns a string like `$12.50` using the currency setting.
- Spec for it.

### 6. Tailwind theme and base layout

- Define the color tokens and font stack from `docs/ui-guidelines.md` using the mechanism of the installed Tailwind setup. Only these tokens are used in views.
- `layouts/application.html.erb`: viewport meta, `<title>` from `content_for :title` with fallback to the restaurant name, header, main with container, footer, flash area.
- Partial `shared/_header.html.erb`: restaurant name, "Menu" link, cart link with count badge (static 0 for now), "Log in" and "Sign up" placeholders (real links come in 02). Mobile friendly (menu button that toggles with a Stimulus `dropdown` controller).
- Partial `shared/_footer.html.erb`.
- Partial `shared/_flash.html.erb` plus Stimulus `flash_controller.js` (auto dismiss notices after 5 seconds, errors stay, close button, `aria-live`).
- Placeholder `HomeController#index` at `root`, simple page with the restaurant name and a one line text. It is replaced by the menu in feature 05.

### 7. Housekeeping

- `README.md`: project description, requirements (Ruby, PostgreSQL, libvips), setup steps (`bin/setup`), how to run (`bin/dev`), how to test, folder map for `docs/`.
- `.gitignore` covers `.env`, `master.key`, `storage/`, `tmp/`.
- `config/environments/development.rb`: letter_opener delivery method, `action_mailer.default_url_options`. Test env: `:test` delivery.
- RuboCop config is present and the whole project passes.

## Acceptance criteria

- [ ] `bin/setup` and `bin/dev` work on a fresh clone and show the placeholder home page styled with the theme.
- [ ] `bundle exec rspec` passes, `bundle exec rubocop` and `bundle exec brakeman -q` are clean.
- [ ] Settings initializer exists and `format_price(1250)` returns `$12.50`.
- [ ] Header, footer and flash behave on mobile and desktop and follow the UI guidelines (no gradients, small type, tokens only).
- [ ] Versions and gem list recorded in `docs/architecture.md`.
- [ ] README written.
- [ ] Documentation step done: `docs/implementation/01-project-setup.md`, `INDEX.md`, `architecture.md`, end-of-task report.
