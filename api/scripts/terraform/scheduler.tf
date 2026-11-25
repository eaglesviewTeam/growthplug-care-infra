# Cloud Scheduler calls each sweep once a day. The endpoints are public but need the CRON_SECRET
# header, so the secret is the only thing that lets a call through. Each module has its own sweep
# (the path is /api/v1/cron/<name>); add a name here when the API gains a new one.

data "google_secret_manager_secret_version" "cron_secret" {
  secret = "CRON_SECRET"
}

locals {
  # name => minute past the hour, so the calls are spread out instead of all landing at once.
  sweeps = {
    "compliance-sweep"   = 0
    "complaint-sweep"    = 2
    "risk-sweep"         = 4
    "document-sweep"     = 6
    "workforce-sweep"    = 8
    "resident-sweep"     = 10
    "care-sweep"         = 12
    "maintenance-sweep"  = 14
    "housekeeping-sweep" = 16
    "catering-sweep"     = 18
    "procurement-sweep"  = 20
    "business-sweep"     = 22
    "continuity-sweep"   = 24
    "transport-sweep"    = 26
    "intelligence-sweep" = 28
    "insights-sweep"     = 30
    "escalation-sweep"   = 40
  }
}

# The single compliance job used to be its own resource; keep its state when it joins the group.
moved {
  from = google_cloud_scheduler_job.compliance_sweep
  to   = google_cloud_scheduler_job.sweep["compliance-sweep"]
}

resource "google_cloud_scheduler_job" "sweep" {
  for_each = local.sweeps

  name        = "${var.service_name}-${each.key}"
  region      = var.region
  description = "Daily ${each.key} for GrowthPlug Care"
  # var.sweep_schedule sets the hour (default 06:00); each sweep adds its own minute offset.
  schedule  = "${each.value} ${element(split(" ", var.sweep_schedule), 1)} * * *"
  time_zone = var.sweep_time_zone

  retry_config {
    retry_count = 1
  }

  http_target {
    http_method = "POST"
    uri         = "${google_cloud_run_service.backend.status[0].url}/api/v1/cron/${each.key}"

    headers = {
      "Content-Type"  = "application/json"
      "x-cron-secret" = data.google_secret_manager_secret_version.cron_secret.secret_data
    }
  }
}
