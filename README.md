# Dinner Dash

Dinner Dash is an online ordering app for a single restaurant, built with Ruby on Rails. Guests browse the menu and fill a cart. Customers log in to check out for delivery or pickup, follow their orders and cancel them while they are still waiting. Admins manage the menu, move orders through the kitchen and watch a sales dashboard.

## Features

- Storefront menu with category filters, search, sorting, pagination and item pages.
- Cart for guests and customers. A guest cart moves into the customer's cart on login or sign up.
- Checkout for delivery or pickup, with prices and totals worked out on the server.
- Customer order history with a status timeline and cancellation while an order is still "ordered".
- Admin area: categories, items with photos (retire instead of delete), order list with search and status tabs, status changes without page reloads, and a dashboard for today, the last 7 days or the last 30 days.
- Accounts with sign up, log in, remember me, password reset by email and account settings.
- Login protection: an account locks after 5 wrong passwords (unlock link by email, or wait 1 hour), idle logins end after 30 minutes (remember me after 2 weeks), and Rack::Attack limits repeated logins and email requests per IP.
- Email confirmation: a new customer can browse and fill a cart at once but places orders only after clicking the emailed link (valid 3 days). A changed email is used only once confirmed.
- Order emails: a confirmation when an order is placed and an email when it becomes preparing, completed or cancelled.

Not included: payments (planned, see `docs/requirements/13-future-payments.md`).

## Stack

| Part | Choice |
|---|---|
| Language and framework | Ruby 4.0.10, Rails 8.1.4.1 |
| Database | PostgreSQL 19.0 |
| Frontend | Server-rendered ERB, Hotwire (Turbo and Stimulus), Tailwind CSS, importmap (no Node) |
| Accounts and access | Devise (authentication, account lock, idle timeout), Pundit (authorization), Rack::Attack (request limits) |
| Files and lists | Active Storage with libvips image variants, Pagy pagination |
| Tests and quality | RSpec, FactoryBot, shoulda-matchers, Capybara, RuboCop, Brakeman, bundler-audit, Bullet |
| Email in development | Letter Opener |

## Setup

You need Ruby 4.0.10, PostgreSQL 19 and libvips.

**libvips on Windows:** download the latest `vips-dev-w64-web-x.y.z.zip` from the [libvips releases](https://github.com/libvips/libvips/releases), extract it, add its `bin` folder to your `PATH`, open a new terminal and check it with `vips.exe --version`.

Make sure PostgreSQL is running. Set `PGUSER` and `PGPASSWORD` (or a `pgpass.conf` file) if your server needs a password. Never commit them.

```powershell
ruby bin/setup --skip-server   # installs gems, creates and migrates the database, loads the seeds
```

Start the app from Git Bash (runs Rails and the Tailwind watcher):

```sh
bin/dev
```

Open [http://localhost:3000](http://localhost:3000).

## Demo data and accounts

`ruby bin/rails db:reset` drops the development database and rebuilds it with the demo data. `ruby bin/rails db:seed` adds anything that is missing and is safe to run again.

The demo data has eight categories, 34 items with photos, and 7 orders for the sample customer in every status, spread over the last week, so the dashboard has numbers.

| Account | Email | Password |
|---|---|---|
| Admin | `admin@dinnerdash.test` | `DinnerDash-Local-2026!` |
| Sample customer | `customer@dinnerdash.test` | `DinnerDash-Local-2026!` |

These are public development accounts. Seeds outside development need `ADMIN_EMAIL` and `ADMIN_PASSWORD` and create no sample customer or orders. Password reset, confirmation, unlock and order emails open in Letter Opener in development. The seeded accounts are already confirmed. Previews of every order email are at `http://localhost:3000/rails/mailers`.

## Environment variables

| Name | Use |
|---|---|
| `PGUSER`, `PGPASSWORD`, `PGHOST`, `PGPORT` | Local PostgreSQL connection (optional) |
| `DATABASE_URL` | Optional database connection override |
| `DINNER_DASH_DATABASE_PASSWORD` | Production database password |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | Admin account created by the seeds outside development |
| `RAILS_MASTER_KEY` | Decrypts `config/credentials.yml.enc` when `config/master.key` is not present |
| `RAILS_MAX_THREADS`, `PORT`, `CI` | Connection pool size, `bin/dev` port, eager loading in CI |
| `APP_HOST`, `APP_PROTOCOL` | Production host and protocol (default `https`) for links in emails |
| `SMTP_USERNAME`, `SMTP_PASSWORD` | SMTP login (Gmail address and App Password). Required in production; in development they switch Letter Opener to real email |
| `SMTP_ADDRESS`, `SMTP_PORT` | SMTP server, default `smtp.gmail.com` and `587` |
| `MAILER_FROM` | Sender address, e.g. `Dinner Dash <your.address@gmail.com>` |

In development, put these in a `.env` file (copy `.env.example`; `.env` is git ignored and loaded by the dotenv gem). Leave `SMTP_USERNAME` empty to keep Letter Opener. If real email fails with `Net::OpenTimeout` in `log/development.log`, the network blocks mail ports (25, 465, 587); try another network such as a phone hotspot. Production runs email jobs with Solid Queue: start `bin/jobs` next to the web server, or set `SOLID_QUEUE_IN_PUMA=1`.

App settings (restaurant name, currency, delivery fee, limits) live in `config/initializers/dinner_dash.rb`.

## Tests and checks

```powershell
bundle exec rspec              # all tests
bundle exec rubocop            # style
bundle exec brakeman -q        # security scan
bundle exec bundler-audit check --update   # known gem vulnerabilities
```

After running a migration, run `ruby bin/rails db:test:prepare` before `bundle exec rspec`.

## Maintenance

```powershell
ruby bin/rails carts:purge_stale
```

Deletes guest carts that have not changed for 30 days (`guest_cart_expiry_days`). In production Solid Queue runs the same cleanup every night at 4am Karachi time (`config/recurring.yml`), as long as the job worker is running.

## Folder map

```
app/controllers/        storefront, cart, checkout and order controllers
app/controllers/admin/  admin controllers, all inherit Admin::BaseController
app/models/             User, Category, Item, Categorization, Cart, CartItem, Order, OrderItem
app/services/           Carts::MergeGuestCart, Orders::PlaceOrder, Orders::ChangeStatus
app/queries/            Dashboard::Stats (dashboard numbers)
app/policies/           Pundit policies (AdminPolicy, CategoryPolicy, ItemPolicy, OrderPolicy)
app/helpers/            formatting and small view helpers
app/javascript/controllers/  Stimulus controllers, one behavior each
app/views/              ERB views; shared partials in app/views/shared
config/initializers/dinner_dash.rb   app settings
db/seeds/               users, menu (with photos in db/seeds/images) and demo orders
docs/                   requirements, architecture, UI guidelines, implementation notes, project walkthrough
spec/                   models, requests, services, policies, queries, helpers, system tests
```

## Screenshots

Put screenshots for the presentation in `docs/screenshots/`.

## Project documentation

`docs/architecture.md` describes the current code, `docs/implementation/` has one note per feature, and `docs/instructions.md` explains how the project is built.
