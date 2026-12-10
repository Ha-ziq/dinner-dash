# Dinner Dash

Dinner Dash is a single-restaurant ordering app built with Ruby on Rails. It is being developed one feature at a time; the current app includes the storefront shell, customer authentication, an admin area, admin management for menu categories and items, a public menu with category filters, search, sorting, and item pages, a cart for guests and customers that merges on login, and checkout where a logged in customer places a delivery or pickup order and sees its confirmation page, and an order history where customers follow each order's status and cancel it while it is still "ordered", and admin order management where admins search and filter all orders and move them through preparing, completed or cancelled, and an admin dashboard with waiting orders, orders, sales, top items, a status breakdown and a daily table for today, the last 7 days or the last 30 days.

## Requirements

- Ruby 4.0.10
- Rails 8.1.4.1
- PostgreSQL 19.0
- libvips for Active Storage image variants

### Install libvips on Windows

Download the latest `vips-dev-w64-web-x.y.z.zip` archive from the [libvips releases](https://github.com/libvips/libvips/releases) and extract it. Add the extracted `vips-x.y.z\bin` directory to your Windows `PATH`, then open a new terminal and verify it with `vips.exe --version`.

## Setup

Make sure PostgreSQL is running and configure the local connection using `PGUSER` and `PGPASSWORD` if your PostgreSQL server requires a password. Do not commit credentials.

```powershell
ruby bin/setup --skip-server
```

This installs the Ruby dependencies and prepares the development database. To start the Rails server and Tailwind watcher:

```sh
bin/dev
```

On Windows, run `bin/dev` from Git Bash. `bin/setup` invokes Rails through Ruby and uses Git Bash to start the dev processes when run without `--skip-server`. The `Procfile.dev` commands invoke Ruby directly so Foreman can start them on Windows.

Open [http://localhost:3000](http://localhost:3000).

## Local development accounts

After preparing the database, run `ruby bin/rails db:seed` to create the local accounts:

- Admin: `admin@dinnerdash.test`
- Sample customer: `customer@dinnerdash.test`
- Development-only password for both: `DinnerDash-Local-2026!`

These are public local-development credentials. Never use them in production. Production seeds require `ADMIN_EMAIL` and `ADMIN_PASSWORD`.

Password reset emails are delivered to Letter Opener in development.

## Maintenance tasks

```powershell
ruby bin/rails carts:purge_stale
```

Deletes guest carts that have not changed for 30 days (`guest_cart_expiry_days` in `config/initializers/dinner_dash.rb`). The number deleted is written to the Rails log. Scheduling the task is not set up yet.

## Tests and checks

```powershell
bundle exec rspec
bundle exec rubocop
bundle exec brakeman -q
```

## Project documentation

The `docs/` folder contains the project requirements, UI guidelines, architecture notes, and implementation walkthroughs. Read `docs/instructions.md` before contributing.
