# 01: Project setup

- Status: partly done (RSpec passed during feature 01, the home page loads, and keyboard controls were confirmed; responsive browser checks remain)
- Date: 2026-12-07
- Branch: Not available (this workspace has no Git metadata)
- Requirement file: docs/requirements/01-project-setup.md

## 1. What this feature does

The Rails app now has a styled placeholder home page and the base storefront layout.
It has shared header, footer, and flash components.
Project settings, price formatting, and the RSpec test setup are in place.
Required gems and development checks are configured.

## 2. Talking points for my lead

- Rails serves the placeholder page from the root route.
- The application layout shares the header, flash area, and footer across pages.
- Tailwind CSS uses named theme tokens for the approved colors and font.
- The restaurant settings live together under `Rails.configuration.x.dinner_dash`.
- Prices are stored as cents and formatted with the configured currency symbol.
- Stimulus controls the mobile navigation and flash-message dismissal.
- RSpec, FactoryBot, shoulda-matchers, Capybara, Bullet, RuboCop, and Brakeman are configured.

## 3. What was built

### Files created

| Path | What it is for |
|---|---|
| `app/controllers/home_controller.rb` | Serves the placeholder home page |
| `app/views/home/index.html.erb` | Shows the restaurant name and one short line |
| `app/helpers/ui_helper.rb` | Formats integer cents as a price |
| `app/views/shared/_header.html.erb` | Shared storefront header and mobile navigation |
| `app/views/shared/_footer.html.erb` | Shared storefront footer |
| `app/views/shared/_flash.html.erb` | Accessible flash messages |
| `app/javascript/controllers/dropdown_controller.js` | Opens and closes the mobile navigation |
| `app/javascript/controllers/flash_controller.js` | Dismisses notices and closes messages on request |
| `config/initializers/dinner_dash.rb` | Stores the feature settings |
| `spec/requests/home_spec.rb` | Checks the root page response |
| `spec/helpers/ui_helper_spec.rb` | Checks price formatting |
| `docs/implementation/01-project-setup.md` | Explains this feature |

### Files changed

| Path | What changed and why |
|---|---|
| `Gemfile` | Added the required authentication, pagination, and test gems |
| `Gemfile.lock` | Locked the installed gem dependencies |
| `Procfile.dev` | Runs Ruby commands explicitly and keeps the Tailwind watcher alive without an interactive terminal |
| `bin/setup` | Runs Rails commands through Ruby and uses Git Bash for the default Windows dev-server launch |
| `README.md` | Added requirements, Windows libvips setup, run commands, and test commands |
| `config/routes.rb` | Routes `/` to `HomeController#index` |
| `config/environments/development.rb` | Configures Letter Opener and Bullet |
| `config/environments/test.rb` | Configures Bullet to raise on detected N+1 queries |
| `app/assets/tailwind/application.css` | Defines the UI color and font theme tokens |
| `app/views/layouts/application.html.erb` | Adds the shared shell, title fallback, and main content container |
| `app/mailers/application_mailer.rb` | Uses the configured default sender |
| `spec/rails_helper.rb` | Loads support files and configures FactoryBot, RSpec, and shoulda-matchers |
| `app/javascript/controllers/hello_controller.js` | Removed unused Rails starter controller |
| `docs/architecture.md` | Recorded environment, dependencies, routes, settings, and decisions |
| `docs/implementation/INDEX.md` | Recorded the feature status and implementation link |

`.gitignore` already covered `.env`, `config/*.key`, storage, and temporary files, so it did not need a change. The existing CI workflows already run RuboCop and Brakeman and do not run the Rails default test command, so they were left unchanged.

## 4. Database changes

Not applicable. This feature adds no application tables or migrations. The PostgreSQL adapter is configured by the generated Rails app. The local server requires a PostgreSQL role and password configured in the shell or through `DATABASE_URL`.

## 5. Routes

| Verb | Path | Controller and action | What it does |
|---|---|---|---|
| GET | `/` | `home#index` | Shows the placeholder home page |
| GET | `/up` | `rails/health#show` | Reports whether Rails can boot |

Rails-generated Active Storage and Action Mailbox routes remain enabled. (Since 2026-12-17 Action Mailbox, Action Text and Action Cable are not loaded; see doc 15.)

## 6. How it works (step by step)

1. The browser sends `GET /`.
2. `config/routes.rb` sends the request to `HomeController#index`.
3. `app/views/home/index.html.erb` sets the page title and renders the restaurant name.
4. `app/views/layouts/application.html.erb` wraps the page with the shared header, flash area, and footer.
5. Tailwind styles the page using tokens from `app/assets/tailwind/application.css`.
6. For prices, `UiHelper#format_price` converts cents to a decimal display using the configured currency symbol.

## 7. Business rules and edge cases

- Settings have the defaults listed in `config/initializers/dinner_dash.rb`.
- Prices passed to the helper are integer cents; the display always has two decimal places.
- Notice and success flashes dismiss after five seconds. Alert and error flashes stay until dismissed.
- Feature 02 replaced the login and sign-up placeholders with real authentication links and pages. The cart remains a placeholder; cart routes are not part of this feature.
- Delivery fee and cart limits are configuration values for later features; this feature does not enforce them.

## 8. Key decisions and why

- Tailwind v4 `@theme` defines the color and font tokens because that is the mechanism in the generated app.
- The starter `bin/dev` processes now invoke Ruby directly so Foreman can spawn them on Windows.
- The Tailwind watch task uses its `always` option so it remains alive when standard input is not an interactive terminal.
- Rails' generated CI files were not changed because they do not invoke the default Rails test command.
- No migration or business model was added because the setup requirement excludes business features.

## 9. Gems and libraries used

| Gem or library | What it does and why |
|---|---|
| Devise | Adds authentication in feature 02; installed now as required by the decided stack |
| Pundit | Adds authorization in feature 03; installed now as required by the decided stack |
| Pagy | Provides pagination for later list pages |
| image_processing | Provides Active Storage image variants; Windows needs the libvips binary on `PATH` |
| rspec-rails | Runs Rails specs and provides request/helper spec support |
| factory_bot_rails | Provides factories for test records |
| faker | Provides sample data for future factories and seeds |
| shoulda-matchers | Provides concise Rails model matchers |
| capybara | Supports browser-style system specs |
| bullet | Reports N+1 queries during development and raises in tests |
| letter_opener | Opens development email deliveries in a browser |
| rubocop-rails-omakase | Existing generated style checker, retained |
| brakeman | Existing generated Rails security scanner, retained |
| Tailwind CSS and Stimulus | Existing generated UI tools, used for theme tokens and small interactions |

The generated Rails app also includes its default framework and deployment gems. Foreman is installed by the generated `bin/dev` script if it is missing; it was not added to the Gemfile.

## 10. Rails concepts used (new ones only)

- **Rails configuration `x`:** `Rails.configuration.x.dinner_dash` keeps app-specific values together. The initializer sets the defaults, and views/helpers read them.
- **Partials:** The layout renders header, footer, and flash partials so shared markup stays in one place.
- **`content_for`:** The home view sets a page-specific title. The layout uses the restaurant name when a page does not set one.
- **View helpers:** `UiHelper#format_price` turns integer cents into a display string without putting formatting code in a view.
- **Stimulus actions and targets:** The dropdown controller connects button clicks and Escape/outside clicks to one menu. The flash controller handles timed and manual dismissal.
- **Tailwind theme tokens:** The `@theme` block generates utility classes from a shared palette and font stack.
- **RSpec request and helper specs:** Request specs exercise routes and responses; helper specs check view formatting behavior.

## 11. Security and access control

Authentication was added in feature 02. Authorization rules are still out of scope until feature 03. Rails CSRF and content-security-policy tags remain enabled, and normal ERB escaping is used. Feature 01 added no security-sensitive database fields or credentials.

## 12. Tests

| Spec | Coverage |
|---|---|
| `spec/requests/home_spec.rb` | The root page returns HTTP 200 and includes the restaurant name |
| `spec/helpers/ui_helper_spec.rb` | `format_price(1250)` returns `$12.50` |

The developer created the missing `dinner_dash_test` database with `psql` and then ran the full `bundle exec rspec` suite. The output showed:

```text
2 examples, 0 failures
```

Other checks completed:

- `bundle exec rubocop`: `30 files inspected, no offenses detected`
- `bundle exec brakeman -q`: `Security Warnings: 0`; `No warnings found`
- `bundle exec rails tailwindcss:build`: completed successfully
- A Rails runner check returned `Dinner Dash` and `$12.50`

## 13. How to try it manually

1. In PowerShell, set the PostgreSQL connection for this terminal without sharing the password:

   ```powershell
   $env:PGHOST = "127.0.0.1"
   $env:PGPORT = "5432"
   $env:PGUSER = "postgres"
   $securePassword = Read-Host "Enter your PostgreSQL password" -AsSecureString
   $env:PGPASSWORD = [System.Net.NetworkCredential]::new("", $securePassword).Password
   ruby bin/setup --skip-server
   bundle exec rspec
   ```

2. Install the Windows libvips archive and add its `bin` folder to `PATH`, as described in the README.
3. Open Git Bash in the project folder and run `bin/dev`.
4. Open `http://localhost:3000` and check the home page and responsive header.

The developer confirmed the home page loads in the browser. `ruby bin/rails db:prepare` completed, and a Rails runner confirmed the active database is `dinner_dash_development`. The developer confirmed the keyboard controls work. Responsive browser checks remain.

## 14. UI notes

The placeholder home page, shared header, mobile navigation, flash messages, footer, and color/font theme were added. The page uses the required small type scale, system font, borders, and focus rings. The desktop home page was confirmed in the browser, and keyboard controls were confirmed by the developer. Responsive checks still need a browser pass.

## 15. Changes to earlier features

None. Feature 01 has no earlier implementation documents to update.

## 16. Known limitations and follow ups

All follow ups are closed (2026-12-10); the original list is kept below for history.

- Complete the responsive and keyboard UI checklist in the browser. Done: feature 12 audited every page at 360, 768 and 1280px and with the keyboard.
- The current Ruby installation emits libvips plugin warnings. Install the full Windows libvips package before using image variants.
- No authentication, authorization, menu, cart, or order behavior was added. Done: features 02 to 12 built them.
- libvips update: image variants work (confirmed in feature 04; `ruby-vips` added in feature 12). The remaining warnings name optional loaders (HEIF, JPEG XL, ImageMagick, OpenSlide, PDF) that the app never uses: uploads are PNG, JPEG or WebP only. They are harmless and need no action.

## Change log

- 2026-12-07: Added project setup, the base storefront shell, theme tokens, settings, and test tooling.
- 2026-12-07: Feature 02 replaced the header's login and sign-up placeholders with authentication links; cart behavior remains a placeholder.
- 2026-12-08: Feature 05 removed the placeholder `HomeController`, its view, and `spec/requests/home_spec.rb`; the root route now serves the storefront menu.
- 2026-12-08: UI redesign. New theme tokens (`sunken`, `cream`, `forest`, `blush`, soft status colors; `success` and `warning` darkened for AA contrast), a system serif `font-display`, shared component classes in `app/assets/tailwind/application.css`, `UiHelper#icon`/`brand_mark`, and restyled layout, header, footer, toasts and 404/422/500 pages. See `docs/ui-guidelines.md`.
- 2026-12-10: Feature 12 removed the unused `jbuilder` gem, the unused PWA views (`app/views/pwa/`) and their commented routes, upgraded `image_processing` to 2.3 (security advisory) and added `ruby-vips`, which 2.x no longer installs itself. `400.html` and `406-unsupported-browser.html` now use the branded error template. `.gitignore` now ignores `/config/*.key`. Page titles are built in the layouts ("Menu | Dinner Dash").
- 2026-12-10: Closed the follow ups (see section 16) and marked the feature done in INDEX.md.
