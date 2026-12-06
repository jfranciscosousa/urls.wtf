# urls.wtf

This is a minimal, privacy-focused URL shortener with no fluff. It uses Svelte, SvelteKit, Tailwind CSS, and Drizzle, and deploys to Vercel.

## Toolchain

Use `mise` as the definitive toolchain manager for this repository. Install the
versions in `.tool-versions` with `mise install`, then run commands through
`mise exec -- <command>` (for example, `mise exec -- pnpm test`). Do not use a
globally installed Node.js, pnpm, or PostgreSQL binary when the `mise` version
is available.

## Local databases

Before running the app or tests, provision and start PostgreSQL through `mise`,
then create two local databases:

- Copy `.env.example` to `.env` and use its `urls_wtf` `DATABASE_URL` for development.
- Copy `.env.test.example` to `.env.test` and use its distinct `urls_wtf_test`
  `DATABASE_URL` for tests.

Never point `.env.test` at a development or production database. `pnpm test`
loads `.env.test` explicitly and applies migrations only to that test database.

## Agent / worktree setup

In a fresh git worktree, run one command:

```sh
mise exec -- pnpm run setup:worktree
```

The script is idempotent and never prompts. It installs dependencies, creates
`.env` and `.env.test` if missing, finds or starts PostgreSQL, creates both
databases, runs migrations, and prints the resulting `DATABASE_URL` values.

- New env files get worktree-specific database names (`urls_wtf_<id>`,
  `urls_wtf_test_<id>`). Parallel worktrees on one server do not collide.
- The script first tries the server in `.env` (default `localhost:5432`, user
  `postgres`, password `postgres`). Another process can already use port 5432
  with a different password. Never run bare `createdb` or `psql` against it: it
  can prompt for a password in a loop. Use `PGPASSWORD`, `-w`, and `</dev/null`.
- If that server is not reachable, the script starts a private PostgreSQL
  (trust auth, `127.0.0.1`, port 54000-54999 chosen per worktree) with data in
  `~/.local/state/urls-wtf/<id>`, and rewrites `DATABASE_URL` in `.env` and
  `.env.test`.

Teardown (stops the private PostgreSQL and deletes its data; it does not touch
a shared server or the env files):

```sh
mise exec -- pnpm run teardown:worktree
```

## Learning more about Effect

This repository uses the Effect TypeScript library.

Before writing any Effect code, read `node_modules/effect/AGENTS.md` completely.
Follow its links when required. For APIs and concepts not covered by the guide,
search the installed source in `node_modules/effect/src`.

[Runtime and dependency maintenance](docs/maintenance.md)
