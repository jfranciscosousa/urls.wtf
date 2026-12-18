# Runtime and dependency maintenance

## Toolchain, CI, and deployment

- `.tool-versions` pins Node, pnpm, and PostgreSQL. CI reads the Node and pnpm versions from this file. Keep `packageManager` in `package.json` and the PostgreSQL service image in `.github/workflows/ci.yml` in sync with these pins.
- `vite.config.ts` sets the Vercel function runtime to `nodejs26.x`. Change it together with `engines.node` in `package.json`.
- Vercel uses Corepack to read `packageManager`. Keep it in sync with `.tool-versions`.
- Vercel production and preview builds have both run `build-prod`, which applies database migrations before the build. Use `build` for checks that must not write to a remote database.
- In `vercel.json`, disable deployments for the current maintenance branch before its first push. Keep the rule specific to that branch so that `master` can deploy. Use the Playwright CI job for a migration and build check against its local PostgreSQL service.

## Dependency holds

- Keep TypeScript at 6.0.3. SvelteKit 3.5.3 and `svelte-check` 4.8.1 support TypeScript 7.1, but not 7.0. The lockfile update for TypeScript 7.1.2 failed the 24-hour release-age check. Retry after 21:07 UTC on 2026-12-18 (checked 2026-12-18).
- Keep `drizzle-kit` and `drizzle-orm` on the same release candidate until stable 1.x releases are available. The latest matched release is `1.0.0-rc.6` (checked 2026-12-18; no stable 1.x exists). It requires snapshot format 10. Run `drizzle-kit up` when a future release requires a new snapshot format, then run `pnpm run db:generate` and check that it produces no SQL migration.
- Keep the 24-hour pnpm release-age policy.

## Dependency audit

- `pnpm-workspace.yaml` overrides the build-only dependency `tar` to 8.1.9. `@vercel/nft` pulls it in through `@mapbox/node-pre-gyp` 2.0.3, which requires `tar@^7.4.0`. Without the override, pnpm resolves 7.5.24 and reports 22 advisories (21 high, 1 moderate). The override is outside the declared range, but the latest production build passed with it. Remove the override when `node-pre-gyp` supports a patched `tar` release (checked 2026-12-18).

## Local checks without environment file changes

Set `DATABASE_URL` to a fresh, isolated local test database. Run `mise exec -- pnpm run db:migrate`, then `mise exec -- pnpm run test:e2e`. Playwright uses port 4173. Use an isolated network namespace when other local tests are running. Remove the test database after the checks.
