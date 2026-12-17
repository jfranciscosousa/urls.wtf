# Runtime and dependency maintenance

## Toolchain, CI, and deployment

- `.tool-versions` pins Node, pnpm, and PostgreSQL. CI reads the Node and pnpm versions from this file. Keep `packageManager` in `package.json` and the PostgreSQL service image in `.github/workflows/ci.yml` in sync with these pins.
- `vite.config.ts` sets the Vercel function runtime to `nodejs26.x`. Change it together with `engines.node` in `package.json`.
- Only `build-prod` applies database migrations as part of the build. Use `build` for checks that must not write to the database.

## Dependency holds

- Keep TypeScript at 6.0.3. TypeScript 7.0.2 fails the type check: SvelteKit 3.5.3 and `svelte-check` 4.8.1 now support TypeScript `^7.1`. TypeScript 7.1.2 was published on 2026-12-17 and the 24-hour release-age policy blocks it. Retry after 2026-12-18 (checked 2026-12-17).
- Keep `drizzle-kit` and `drizzle-orm` on the same release candidate until stable 1.x releases are available. The latest matched release is `1.0.0-rc.6` (checked 2026-12-17; the npm `latest` tag is 0.x and no stable 1.x exists). It requires snapshot format 10. Run `drizzle-kit up` when a future release requires a new snapshot format, then run `pnpm run db:generate` and check that it produces no SQL migration.
- Keep the 24-hour pnpm release-age policy.

## Dependency audit

- `pnpm-workspace.yaml` overrides `tar` to 8.1.9. The Vercel build tool pulls in `tar` through `@vercel/nft` and `@mapbox/node-pre-gyp` 2.0.3, which declares `tar@^7.4.0`. `tar` 7 has 22 advisories fixed only in 8. The override is outside the declared range. It is verified by a green production build and CJS `require('tar')`, and the path is build-time only (the production audit was always clean). Remove the override when `node-pre-gyp` supports `tar` 8 (checked 2026-12-17). If a Vercel build fails in `node-pre-gyp`, remove the override first.
- `vercel.json` disables deployments for the current maintenance branch only. Replace the branch name for each new maintenance branch. Verify that Vercel production builds run `build-prod` (migrations) before you publish a maintenance branch.

## Local checks without environment file changes

Set `DATABASE_URL` to a fresh, isolated local test database. Run `mise exec -- pnpm run db:migrate`, then `mise exec -- pnpm run test:e2e`. Playwright uses port 4173. Use an isolated network namespace when other local tests are running. Remove the test database after the checks.
