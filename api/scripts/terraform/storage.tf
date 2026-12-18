# Private bucket for uploaded evidence. Nothing is public: the API streams each file
# after checking the caller's permission.

locals {
  files_bucket = var.files_bucket_name != "" ? var.files_bucket_name : "${var.project_id}-growthplug-care-files"
}

resource "google_storage_bucket" "files" {
  name                        = local.files_bucket
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  # The evidence in here is the record of care, so the bucket must outlive everything else. Terraform will fail any plan
  # that would delete or replace it (a rename, a removed block, `terraform destroy`) instead of wiping the files.
  # force_destroy stays false, so even a deliberate delete is refused while the bucket still holds objects.
  force_destroy = false

  versioning {
    enabled = true
  }

  # Keep the previous version of an overwritten or deleted file for 30 days, then drop it.
  lifecycle_rule {
    condition {
      days_since_noncurrent_time = 30
    }
    action {
      type = "Delete"
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_storage_bucket_iam_member" "api_files" {
  bucket = google_storage_bucket.files.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}
