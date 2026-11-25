# GrowthPlug Care Infrastructure

Terraform and the **centralised deployment workflows** for GrowthPlug Care. This repository holds no
application code: that lives in the sibling `growthplug-care` repository, whose workflows call the ones here.

## Where things run

| | Development | Production |
|---|---|---|
| API | Render (`render.yaml` in the app repo) | Cloud Run (`api/scripts/terraform`) |
| Tenant app | Firebase Hosting, `growthplug-care-dev` | Firebase Hosting, `growthplug-care` |
| Admin app | Firebase Hosting, `admin-growthplug-care-dev` | Firebase Hosting, `admin-growthplug-care` |
| Files | Private GCS bucket (own bucket) | Private GCS bucket (created by Terraform) |
| Daily sweeps (17, one per module) | GitHub Actions (`cron-development-sweep.yml`) | Cloud Scheduler (`scheduler.tf`) |
| Infrastructure as code | None, see `docs/DEVELOPMENT_ENVIRONMENT.md` | Terraform |

## Layout

```
api/scripts/terraform/      Cloud Run, Secret Manager access, file bucket, Cloud Scheduler
tenant/scripts/terraform/   Firebase Hosting for the tenant app
admin/scripts/terraform/    Firebase Hosting for the admin app
.github/workflows/          Reusable workflows the app repo calls
docs/                       Development environment notes and the setup checklist
```

## Workflows

| Workflow | Purpose |
|---|---|
| `ci-validate.yml` | install, typecheck, lint, test, build, dependency audit |
| `deploy-render.yml` | development API: triggers the Render deploy hook and waits until it is healthy |
| `deploy-cloudrun.yml` | production API: image, migrations, Terraform, release |
| `deploy-firebase.yml` | both apps, both environments: Terraform, build, Hosting |

The app repo triggers them from **Deployment | Development** (on `develop`) and **Deployment | Production**
(on `main`). Pull requests into `main` must come from `develop` (branch gatekeeper).

**Two things make this work, and both fail silently if missed:**

1. Both repositories must be in the same GitHub organisation, and this repository's *Settings, Actions,
   Access* must be **"Accessible from repositories in the organization"**. Replace `eaglesviewTeam` in the
   `uses:` lines of the app repo's workflows (and in the `infra_repository` defaults here) with the real
   organisation name.
2. `secrets: inherit` passes the caller's environment secrets through, so the workflows read `secrets.*` directly.

Start with `docs/SETUP_CHECKLIST.md`.
