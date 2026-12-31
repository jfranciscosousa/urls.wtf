# Runtime and dependency maintenance

## Toolchain, CI, and deployment

- `.tool-versions` pins Node, pnpm, and PostgreSQL. CI reads the Node and pnpm versions from this file. Keep `packageManager` in `package.json` and the PostgreSQL service image in `.github/workflows/ci.yml` in sync with these pins.
- `vite.config.ts` sets the Vercel function runtime to `nodejs26.x`. Change it together with `engines.node` in `package.json`.
- Vercel uses Corepack to read `packageManager`. Keep it in sync with `.tool-versions`. Build logs show the selected pnpm version and Node major.
- Vercel production and preview builds have both run `build-prod`, which applies database migrations before the build. In `vercel.json`, disable deployments for the current maintenance branch before its first push. Keep the rule specific to that branch so that `master` can deploy.
- GitHub CI runs lint, type checks, and Chromium tests on pull requests and pushes to `master`. The Playwright job applies migrations to its local PostgreSQL service and runs `build`, including Vercel function packaging. Use it when the branch safeguard disables the Vercel preview. CodeQL runs on pushes to `master` and pull requests that target `master`.

## Dependency holds

- Keep `drizzle-kit` and `drizzle-orm` on the same release candidate until both have stable 1.x releases. The latest matched release is `1.0.0-rc.6` (checked 2026-12-31). It requires snapshot format 10. Run `drizzle-kit up` when a future release requires a new snapshot format. Run `pnpm exec svelte-kit sync` before `pnpm run db:generate` and check that the upgrade does not generate a SQL migration.
- Keep the 24-hour pnpm release-age policy. SvelteKit `3.7.1` becomes eligible after 09:24 UTC on 2027-01-01. The lockfile uses `3.7.0` (checked 2026-12-31).

## Dependency audit

- `pnpm-workspace.yaml` overrides `@mapbox/node-pre-gyp` to use `tar` 8.2.3. The declared range `^7.4.0` resolves to 7.5.24, which has 33 advisories. Remove the override when `node-pre-gyp` allows a patched version (checked 2026-12-31).
- The workspace also overrides `@vercel/nft` to use `glob` 15.0.20. The declared range `^14.0.7` has no fix for [GHSA-ph72-6qx5-m2gq](https://github.com/advisories/GHSA-ph72-6qx5-m2gq) or [GHSA-w4g8-mp59-hhc3](https://github.com/advisories/GHSA-w4g8-mp59-hhc3). Remove the override when `@vercel/nft` allows a patched version (checked 2026-12-31).
- Both overrides affect the Vercel build toolchain. The full and production pnpm audits report no known vulnerabilities (checked 2026-12-31).

## Local checks without environment file changes

Set `DATABASE_URL` to a fresh, isolated local test database. Run `mise exec -- pnpm run db:migrate`, then `mise exec -- pnpm run test:e2e`. Playwright uses port 4173. Use an isolated network namespace when other local tests are running. Remove the test database after the checks.
