# Every runtime secret is looked up here and granted to the Cloud Run service account
# individually: least privilege per secret rather than a project-wide accessor role.
# Create each one in Secret Manager before the first deploy (see docs/SETUP_CHECKLIST.md).
# Adding a secret means adding it to this list and nothing else.

locals {
  secret_names = [
    "APP_NAME",
    "API_BASE_URL",
    "TENANT_URL",
    "ADMIN_URL",
    "CORS_ORIGIN",
    "DATABASE_URL",
    "DIRECT_URL",
    "JWT_SECRET",
    "JWT_EXPIRES_IN",
    "ENCRYPTION_SECRET",
    "CRON_SECRET",
    "SMTP_HOST",
    "SMTP_PORT",
    "SMTP_SECURE",
    "SMTP_USER",
    "SMTP_PASS",
    "SMTP_FROM_EMAIL",
    "SMTP_FROM_NAME",
    "GEMINI_API_KEY",
  ]

  secret_env = { for name in local.secret_names : name => name }
}

data "google_secret_manager_secret" "runtime" {
  for_each  = toset(local.secret_names)
  secret_id = each.value
}

resource "google_secret_manager_secret_iam_member" "runtime_access" {
  for_each  = data.google_secret_manager_secret.runtime
  secret_id = each.value.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}
