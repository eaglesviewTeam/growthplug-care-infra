# Development environment

Development has **no infrastructure as code** on purpose. Render is configured by `render.yaml` in the app
repo plus a few dashboard values, and Terraform would add a second source of truth for a throwaway environment.

```
GitHub Actions (manual run on `develop`)
   ├── deploy-render.yml   ──POST──▶ Render deploy hook ──▶ builds and migrates ──▶ growthplug-care-api
   └── deploy-firebase.yml ──builds in Actions──▶ Firebase Hosting (dev sites in the production project)
```

## Frontends: same Firebase project as production, their own sites

| App | Production site | Development site |
|---|---|---|
| Tenant | `growthplug-care` | `growthplug-care-dev` |
| Admin | `admin-growthplug-care` | `admin-growthplug-care-dev` |

Set on the GitHub **`development` environment** (not at repository level, or production's values would leak
into it): `FIREBASE_HOSTING_SITE_TENANT`, `FIREBASE_HOSTING_SITE_ADMIN`. The first deploy creates the sites.

**Why production cannot be overwritten.** `.firebaserc` maps the `tenant` and `admin` targets to the
production sites. `deploy-firebase.yml` clears the target before applying the environment's own site, and
refuses a non-production deploy whose site is listed in `.firebaserc`.

## The API on Render

* **Database.** Create a Postgres database (Render's free one expires after 30 days, so a Supabase or Neon free
  project is steadier) and set `DATABASE_URL` and `DIRECT_URL`. Migrations run in Render's build step.
* **Files.** Render has no persistent disk, so uploads go to a private GCS bucket: create one (dev only), make a
  service account with *Storage Object Admin* on it, and put the key in `GCS_CREDENTIALS_JSON`.
* **Email.** Set the `SMTP_*` values. Until `SMTP_HOST` is set the API logs the link instead of sending.
* **Sleeping.** A free instance sleeps after 15 idle minutes and takes about 50 seconds to wake. The deploy
  workflow waits for it; the first request after a quiet spell is slow.
* **Daily sweeps.** The API has one sweep per module (`/api/v1/cron/<name>-sweep`: compliance, complaint, risk, document, workforce, resident, care, maintenance, housekeeping, catering, procurement, business, continuity, transport, intelligence, insights and escalation). `INTERNAL_CRON=false` turns the in-process timer off. `cron-development-sweep.yml` calls the
  sweep over HTTP (uncomment its schedule when ready). It needs `API_BASE_URL` (variable) and `CRON_SECRET`
  (secret, the same value as on the Render service) on the `development` environment.
* **Demo data.** The deploy only creates the platform admin (when `SEED_ADMIN_EMAIL` and `SEED_ADMIN_PASSWORD`
  are set). To load the CarePlus Paradise demo data for a workshop, run `npm run db:seed` once against the dev database
  from your machine with `DATABASE_URL` pointed at it. Never do this against production.

## Rolling back

Render redeploys the latest commit on `develop`; roll back from the dashboard (service, Deploys, Rollback).
Frontends can be redeployed from an older commit only on production (`rollback_commit_sha`).
