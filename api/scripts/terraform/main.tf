# Cloud Run for the GrowthPlug Care API. Secrets and their IAM bindings are in
# secrets.tf; the private file bucket in storage.tf; the daily sweep in scheduler.tf.

terraform {
  required_version = ">= 1.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }

  backend "gcs" {}
}

provider "google" {
  project = var.project_id
  region  = var.region
}

resource "google_service_account" "cloud_run_sa" {
  account_id   = "${var.service_name}-sa"
  display_name = "GrowthPlug Care API runtime"
}

resource "google_cloud_run_service" "backend" {
  name     = var.service_name
  location = var.region

  template {
    spec {
      timeout_seconds      = 60
      service_account_name = google_service_account.cloud_run_sa.email

      containers {
        image = var.image

        ports {
          container_port = 4100
        }

        resources {
          limits = {
            cpu    = "1"
            memory = var.memory
          }
        }

        env {
          name  = "NODE_ENV"
          value = "production"
        }

        env {
          name  = "PORT"
          value = "4100"
        }

        env {
          name  = "API_VERSION"
          value = "v1"
        }

        # Files live in the private bucket; Cloud Run has no persistent disk.
        env {
          name  = "STORAGE_PROVIDER"
          value = "gcs"
        }

        env {
          name  = "GCS_BUCKET"
          value = google_storage_bucket.files.name
        }

        # Cloud Scheduler calls the sweep, so the in-process timer stays off.
        env {
          name  = "INTERNAL_CRON"
          value = "false"
        }

        dynamic "env" {
          for_each = local.secret_env
          content {
            name = env.key
            value_from {
              secret_key_ref {
                name = env.value
                key  = "latest"
              }
            }
          }
        }
      }
    }

    metadata {
      annotations = {
        "autoscaling.knative.dev/minScale" = tostring(var.min_instances)
        "autoscaling.knative.dev/maxScale" = tostring(var.max_instances)
      }
    }
  }

  traffic {
    percent         = 100
    latest_revision = true
  }
}

# The API is the public entry point for the apps; its own JWT guards are the access control.
resource "google_cloud_run_service_iam_member" "public_access" {
  service  = google_cloud_run_service.backend.name
  location = google_cloud_run_service.backend.location
  role     = "roles/run.invoker"
  member   = "allUsers"
}

resource "google_cloud_run_domain_mapping" "api_domain" {
  count    = var.api_domain == "" ? 0 : 1
  name     = var.api_domain
  location = google_cloud_run_service.backend.location

  metadata {
    namespace = var.project_id
  }

  spec {
    route_name = google_cloud_run_service.backend.name
  }
}
