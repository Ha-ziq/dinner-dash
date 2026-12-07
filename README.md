# Dinner Dash

Dinner Dash is a single-restaurant ordering app built with Ruby on Rails. It is being developed one feature at a time; the current app has a styled placeholder home page and the project setup tools.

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

## Tests and checks

```powershell
bundle exec rspec
bundle exec rubocop
bundle exec brakeman -q
```

## Project documentation

The `docs/` folder contains the project requirements, UI guidelines, architecture notes, and implementation walkthroughs. Read `docs/instructions.md` before contributing.
