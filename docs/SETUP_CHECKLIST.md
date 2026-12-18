# Setup checklist

Do these once. Names marked **(set)** are for you to choose or create.

## 1. Repositories
1. Put `growthplug-care` and `growthplug-care-infra` in the **same GitHub organisation**.
2. In the infra repo: *Settings, Actions, General, Access* → "Accessible from repositories in the organization".
3. Replace `eaglesviewTeam` with the organisation name in `growthplug-care/.github/workflows/*.yml` and in the
   `infra_repository` defaults of `deploy-cloudrun.yml` and `deploy-firebase.yml`.
4. Create the branches `develop` and `main`.
5. Replace `growthplug-care-REPLACE` in `growthplug-care/.firebaserc` with the Firebase project id.

## 2. Google Cloud and Firebase
1. One GCP project with Firebase enabled (set `FIREBASE_PROJECT_ID`).
2. A service account for the pipeline with: Cloud Run Admin, Service Account User, Secret Manager Accessor,
   Storage Admin (container images and Terraform state), Cloud Scheduler Admin, Firebase Hosting Admin, and
   Service Usage Admin. Export its JSON key and base64 it: `base64 -i key.json | pbcopy`.
3. A GCS bucket for Terraform state, with versioning on (set `TF_STATE_BUCKET`).
4. Enable the APIs: Cloud Run, Cloud Scheduler, Secret Manager, Container Registry, Cloud Storage, Firebase Hosting.
5. **Production secrets** in Secret Manager (exact names, all required before the first deploy):
   `APP_NAME`, `API_BASE_URL`, `TENANT_URL`, `ADMIN_URL`, `CORS_ORIGIN`, `DATABASE_URL`, `DIRECT_URL`, `JWT_SECRET`,
   `JWT_EXPIRES_IN` (`12h`), `ENCRYPTION_SECRET`, `CRON_SECRET`, `SMTP_HOST`, `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`,
   `SMTP_PASS`, `SMTP_FROM_EMAIL`, `SMTP_FROM_NAME`, `GEMINI_API_KEY`.
   `GEMINI_API_KEY` is a Google AI Studio key for the AI features (inspection report reading, drafting, policy quizzes). Terraform
   looks every secret up, so create it before the first deploy after this change, even with a placeholder value: the app
   answers from rules when the key is wrong or empty. Create it with
   `printf '%s' "$KEY" | gcloud secrets create GEMINI_API_KEY --data-file=-`. The models default to `gemini-2.5-pro` and
   `gemini-2.5-flash`; set `GEMINI_MODEL` or `GEMINI_FAST_MODEL` on the service only to change them.
   Generate the three random ones with `openssl rand -base64 48`. **Never change `ENCRYPTION_SECRET` later**:
   stored authenticator seeds cannot be read with a different one.
   `API_BASE_URL` is the Cloud Run URL from the first deploy (or the custom domain), so deploy once, read the URL
   from the Terraform output, then fill it in and redeploy. `CORS_ORIGIN` is the production Firebase origins,
   comma-separated.
6. Production database: any managed Postgres reachable from Cloud Run (Cloud SQL, Neon, Supabase). Use a pooled
   URL for `DATABASE_URL` and a direct one for `DIRECT_URL`.
7. After the first deploy, create the platform administrator once:
   `SEED_ADMIN_EMAIL=… SEED_ADMIN_PASSWORD=… npm run db:seed:prod` with `DATABASE_URL` and `DIRECT_URL` set to the
   production database.

## 3. GitHub environments (in `growthplug-care`)
Create environments `development` and `production`.

| Name | Kind | development | production |
|---|---|---|---|
| `GH_PAT` | secret | token that can read the infra repo | same |
| `GCP_SERVICE_KEY` | secret | base64 service account key | same |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | secret | preferred over the key: `projects/<number>/locations/global/workloadIdentityPools/<pool>/providers/<provider>` | same |
| `GCP_SERVICE_ACCOUNT` | secret | preferred over the key: deployer service account email | same |
| `GCP_PROJECT_ID`, `GCP_REGION` | secret | not used (no Terraform for dev API) | project id, `europe-west1` |
| `FIREBASE_PROJECT_ID` | secret | Firebase project id | same |
| `FIREBASE_SERVICE_KEY` | secret | base64 service account key | same |
| `RENDER_DEPLOY_HOOK_URL_API` | secret | Render service's deploy hook | not used |
| `RENDER_API_KEY` | secret | Render API key (lets the workflow wait for the build) | not used |
| `CRON_SECRET` | secret | same value as on Render | not used (Scheduler reads Secret Manager) |
| `API_BASE_URL` | variable | the Render service URL | the Cloud Run URL or domain |
| `API_VERSION` | variable | `v1` | `v1` |
| `FIREBASE_HOSTING_SITE_TENANT` | variable | `growthplug-care-dev` | `growthplug-care` |
| `FIREBASE_HOSTING_SITE_ADMIN` | variable | `admin-growthplug-care-dev` | `admin-growthplug-care` |
| `TF_STATE_BUCKET` | variable | not used | the state bucket |

Protect `production` with required reviewers so nobody can deploy it unattended.

## 4. Render (development API)
1. New, Blueprint, pick the `growthplug-care` repo (reads `render.yaml`).
2. Fill the `sync: false` values: `API_BASE_URL`, `TENANT_URL`, `ADMIN_URL`, `CORS_ORIGIN`, `DATABASE_URL`,
   `DIRECT_URL`, `GCS_BUCKET`, `GCS_CREDENTIALS_JSON`, `SMTP_*`, and optionally `SEED_ADMIN_*`.
3. Copy the service's deploy hook into the `development` environment as `RENDER_DEPLOY_HOOK_URL_API`.

## 5. First deploy
1. Development: run **Deployment | Development** on `develop`.
2. Production: merge `develop` into `main` by pull request, then run **Deployment | Production** on `main`.
   Deploy the API first, copy the URL into the `API_BASE_URL` secret and variable, then deploy the apps.

## 6. Email
Both environments use plain SMTP (`SMTP_HOST`, `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASS`,
`SMTP_FROM_EMAIL`). The sending domain needs SPF and DKIM or invitations will land in spam.
