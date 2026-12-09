# Claude instructions for Dinner Dash

This is a Ruby on Rails app that is built one feature at a time.

Before doing any work, read `docs/instructions.md` and follow it exactly. It is the source of truth for how to work in this repo. If this file and `docs/instructions.md` ever disagree, `docs/instructions.md` wins.

Rules you must never skip:

1. Before coding, read `docs/instructions.md`, `docs/architecture.md`, `docs/implementation/INDEX.md` and the requirement file for the current feature in `docs/requirements/`. Read `docs/ui-guidelines.md` for anything visual (views, emails, styles).
2. Build only the feature you were asked to build. Do not build ahead.
3. When the feature works and the tests pass, you MUST write `docs/implementation/NN-feature-name.md` from `docs/implementation/_TEMPLATE.md`, then update `docs/implementation/INDEX.md` and `docs/architecture.md`. Do this automatically. The developer will not remind you.
4. End every task with the short report described in section 3 of `docs/instructions.md`. After every feature that is marked done, also post the walkthrough of that feature only (not the whole app) described in section 3.1 (gems and tools, database, code with excerpts, request flow, tests, and every issue hit and how it was solved). Do this automatically.
5. Never say tests pass unless you actually ran them and saw them pass.
6. If a requirement is unclear, stop and ask. Do not guess.
7. The developer performs all Git actions. Never run Git commands, not even read-only ones like `git status`, `git diff` or `git log`. Never create or switch branches, stage, commit, push, pull, merge, stash, rebase, amend, or otherwise change Git state. You may only suggest a commit message.

## Environment notes

- Windows machine. Run Rails commands through Ruby (`ruby bin/rails ...`); start the app with `bin/dev` from Git Bash.
- Database access: the developer stored the local PostgreSQL credentials outside the repo (the `PGUSER` user environment variable and `%APPDATA%\postgresql\pgpass.conf`), so the agent shell can run migrations and tests itself. Never print, copy or commit those credentials.
- After running a migration, run `ruby bin/rails db:test:prepare` before `bundle exec rspec`. The test database is not refreshed automatically and the suite aborts with "Migrations are pending".
- If the agent shell still cannot connect, ask the developer to run the command and paste the output.
