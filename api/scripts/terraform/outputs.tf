output "service_url" {
  description = "Public URL of the Cloud Run service"
  value       = google_cloud_run_service.backend.status[0].url
}

output "service_name" {
  description = "Cloud Run service name"
  value       = google_cloud_run_service.backend.name
}

output "files_bucket" {
  description = "Private bucket holding uploaded evidence"
  value       = google_storage_bucket.files.name
}

output "runtime_service_account" {
  description = "Service account the API runs as"
  value       = google_service_account.cloud_run_sa.email
}
