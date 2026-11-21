# Cloud Scheduler calls the compliance sweep once a day. The endpoint is public but needs
# the CRON_SECRET header, so the secret is the only thing that lets a call through.

data "google_secret_manager_secret_version" "cron_secret" {
  secret = "CRON_SECRET"
}

resource "google_cloud_scheduler_job" "compliance_sweep" {
  name        = "${var.service_name}-compliance-sweep"
  region      = var.region
  description = "Raises due review tasks, reminds owners and escalates overdue work"
  schedule    = var.sweep_schedule
  time_zone   = var.sweep_time_zone

  retry_config {
    retry_count = 1
  }

  http_target {
    http_method = "POST"
    uri         = "${google_cloud_run_service.backend.status[0].url}/api/v1/cron/compliance-sweep"

    headers = {
      "Content-Type"  = "application/json"
      "x-cron-secret" = data.google_secret_manager_secret_version.cron_secret.secret_data
    }
  }
}
