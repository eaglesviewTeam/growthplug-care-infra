variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "GCP region for Cloud Run, the file bucket and Cloud Scheduler"
  type        = string
  default     = "europe-west1" # Belgium: Cloud Run domain mappings are not available in London (europe-west2)
}

variable "service_name" {
  description = "Cloud Run service name"
  type        = string
  default     = "growthplug-care-api"
}

variable "image" {
  description = "Container image to deploy"
  type        = string
}

variable "min_instances" {
  description = "Minimum number of instances. 0 scales to zero when idle; use 1 to avoid cold starts."
  type        = number
  default     = 0
}

variable "max_instances" {
  description = "Maximum number of instances"
  type        = number
  default     = 5
}

variable "memory" {
  description = "Memory per instance. PDF reports need more than the 512Mi default."
  type        = string
  default     = "1Gi"
}

variable "api_domain" {
  description = "Custom domain for the API. Leave empty to skip the domain mapping."
  type        = string
  default     = ""
}

variable "files_bucket_name" {
  description = "Private bucket for uploaded evidence. Empty uses <project_id>-growthplug-care-files."
  type        = string
  default     = ""
}

variable "sweep_schedule" {
  description = "Cron schedule for the daily sweeps. Only the hour is used (default 06:00); each sweep adds its own minute offset in scheduler.tf"
  type        = string
  default     = "0 6 * * *"
}

variable "sweep_time_zone" {
  description = "Time zone the sweep schedule is read in"
  type        = string
  default     = "Europe/London"
}
