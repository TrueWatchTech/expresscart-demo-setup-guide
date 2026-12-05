# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Truewatchshop is an ExpressCart-based Node.js ecommerce sandbox instrumented for Truewatch observability training. It runs as an Express/Handlebars app backed by MongoDB, with Nginx in front for reverse proxying and RUM script injection.

## Commands

```bash
npm install                  # install Node dependencies
npm start                    # run app via node app.js on port 1111
npm run dev                  # run app with pm2-dev
npm test                     # run AVA test suite in test/specs/*.js
npm run lint                 # run ESLint over repository
npm run testdata             # seed demo data using lib/testdata.js
```

Single test file:

```bash
npx ava test/specs/cart.js
```

Single AVA test title/pattern:

```bash
npx ava test/specs/cart.js --match='cart*'
```

Docker development stack:

```bash
docker-compose build
docker-compose up -d
docker exec -it expresscart npm run testdata
docker-compose down
```

Kubernetes manifests live in `k8s/` and are wired with `k8s/kustomization.yaml`:

```bash
docker build -t expresscart:local .       # image expected by k8s Deployment
kubectl apply -k k8s                      # deploy namespace/services/deployments/PVCs
kubectl -n expresscart-demo get pods      # check rollout
kubectl -n expresscart-demo port-forward svc/expresscart-nginx 8080:8080
kubectl -n expresscart-demo apply -f k8s/job-testdata.yaml
kubectl -n expresscart-demo logs -l job-name=expresscart-testdata -f
```

## Runtime Architecture

- `app.js` is main entrypoint. It initializes `dd-trace`, Pyroscope, Winston logging, config/schema validation, i18n, Handlebars helpers, sessions, MongoDB connection, indexing, and route mounting.
- `docker-compose.yml` starts three services: `expresscart` on `1111`, `nginx` on `8080`, and `mongodb` on `27017` with persisted `expresscart-mongo-data` volume. Browse through Nginx at `http://localhost:8080/`; admin dashboard is `http://localhost:8080/admin/dashboard`.
- `nginx/conf.d/default.conf` proxies `:8080` to `expresscart:1111` and injects Truewatch RUM via `sub_filter` before `</head>`.
- `config/settings.json` is base application config. `lib/config.js` merges optional `config/settings-local.json` and environment overrides, derives `themeViews`, and dynamically loads enabled modules from `lib/modules/`.
- `lib/db.js` owns MongoDB connection setup and attaches collection shortcuts (`db.products`, `db.orders`, etc.). In tests, database name is forced to `expresscart-test`.

## Application Structure

- `routes/index.js` handles storefront, checkout, cart, customer-facing payment flow, product browsing, sitemap/google products, and review creation.
- `routes/admin.js` handles admin auth, setup, dashboard, products, orders, settings, uploads, discounts, and API/admin operations.
- Other route files split domain-specific admin/customer actions: `routes/product.js`, `routes/order.js`, `routes/customer.js`, `routes/user.js`, `routes/reviews.js`, `routes/transactions.js`.
- `lib/common.js`, `lib/cart.js`, `lib/menu.js`, `lib/paginate.js`, `lib/indexing.js`, and `lib/schema.js` hold shared business logic used across routes.
- Payment integrations live in `lib/payments/`; payment configuration and JSON schemas live under `config/payment/`. Docker Compose currently enables Stripe emulation with `STRIPE_EMULATION_ENABLED=true` and `STRIPE_EMULATION_MODE=success`.
- Pluggable ecommerce modules (`shipping-basic`, `discount-voucher`, `reviews-basic`) live in `lib/modules/` and are selected by `config.settings.modules.enabled`.
- Handlebars views live in `views/`; active storefront theme templates live under `views/themes/<theme>/` and are selected by `config.theme`.
- Static assets live in `public/`; source and minified CSS/JS are committed side by side.

## Testing Notes

- Seeded demo credentials from README are admin `owner@test.com` / `test` and customer `test@test.com` / `test`.
- Tests use AVA + Supertest. `test/helper.js` imports `app.js`, waits for `appStarted`, clears Mongo collections, loads `bin/testdata.json`, creates CSRF token, and runs search indexing before specs.
- AVA config in `package.json` runs tests serially with `NODE_ENV=test`, timeout `10s`, and files `./test/specs/*.js`.
- Tests need a reachable MongoDB instance using configured connection string; `lib/db.js` switches only database name to `expresscart-test`, not host.

## Observability Notes

- `app.js` requires `dd-trace`, `@pyroscope/nodejs`, `winston`, and `express-winston`. Dockerfile installs these after `npm install` even though some are not declared in `package.json`.
- Docker Compose passes `DD_*` environment variables from `.env` into app, Nginx, and Mongo containers.
- Do not paste or rotate real Truewatch tokens while editing docs/config unless user asks; current repository contains training/example observability configuration.
