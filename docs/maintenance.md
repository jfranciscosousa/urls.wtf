# Runtime and dependency maintenance

## Toolchain, CI, and deployment

- `.tool-versions` pins Node, pnpm, and PostgreSQL. CI reads the Node and pnpm versions from this file. Keep `packageManager` in `package.json` and the PostgreSQL service image in `.github/workflows/ci.yml` in sync with these pins.
- `vite.config.ts` sets the Vercel function runtime to `nodejs26.x`. Change it together with `engines.node` in `package.json`.
- Only `build-prod` applies database migrations as part of the build. Use `build` for checks that must not write to the database.

## Dependency holds

- Keep TypeScript at 6.0.3. TypeScript 7.0.2 fails the type check: SvelteKit 3.5.2 requires at least 7.1 for TypeScript 7, and `svelte-check` 4.7.9 supports only 5 and 6. Retry when both tools support the same stable TypeScript 7 release (checked 2026-12-10).
- Keep `drizzle-kit` and `drizzle-orm` on the same release candidate until stable 1.x releases are available. The latest matched release is `1.0.0-rc.6` (checked 2026-12-10). It requires snapshot format 10. Run `drizzle-kit up` when a future release requires a new snapshot format, then run `pnpm run db:generate` and check that it produces no SQL migration.
- Keep the 24-hour pnpm release-age policy.

## Dependency audit

- The full pnpm audit reports [22 advisories for `tar`](https://github.com/advisories?query=ecosystem%3Anpm+affects%3Atar) (21 high, 1 moderate). The Vercel build tool pulls in `tar` 7.5.24 through `@vercel/nft` 1.11.22 and `@mapbox/node-pre-gyp` 2.0.3. `node-pre-gyp` requires `tar` 7. The remaining fixes require `tar` 8.0.2 or later. Do not force an incompatible major version. Retry when the adapter removes this path or `node-pre-gyp` supports a patched version (checked 2026-12-10). The production audit reports no findings.
- Open `tar` advisories: GHSA-25mm-r35j-6hgm, GHSA-mhqm-9wj8-w7r4, GHSA-jmj2-9c5q-vw73, GHSA-hqgx-p3r3-2cfg, GHSA-gvrf-jx37-rjv5, GHSA-6wwr-g865-f46r, GHSA-4pf9-5fpx-xmr6, GHSA-3wwj-8j6r-q339, GHSA-98v3-7xjr-fg83, GHSA-wpwg-r92p-fjjh, GHSA-rgjp-p5j7-w36x, GHSA-qv2w-fc3h-pm27, GHSA-p96f-8xj2-g85p, GHSA-mpg7-vg3p-wc3m, GHSA-ffhw-4r4q-5cwv, GHSA-7c32-79xj-j3jp, GHSA-72fp-85cc-g945, GHSA-xm6h-2993-3ch9, GHSA-9hmx-4f52-v64x, GHSA-9239-v992-p74f, GHSA-5qxq-cgm8-6j7r, and GHSA-343g-5v7x-x325.

## Local checks without environment file changes

Set `DATABASE_URL` to a fresh, isolated local test database. Run `mise exec -- pnpm run db:migrate`, then `mise exec -- pnpm run test:e2e`. Playwright uses port 4173. Use an isolated network namespace when other local tests are running. Remove the test database after the checks.
