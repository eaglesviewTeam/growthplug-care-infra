# Firebase Hosting for the GrowthPlug Care tenant app.
# No Firestore or Firebase Auth: this project uses Hosting only, with the
# NestJS API and Postgres behind it.

terraform {
  required_version = ">= 1.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
    # google_firebase_hosting_custom_domain is a beta-only resource.
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 6.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

provider "google-beta" {
  project = var.project_id
  region  = var.region
}

variable "project_id" {
  description = "GCP project backing the Firebase project"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "europe-west2"
}

variable "hosting_site_id" {
  description = "Firebase Hosting site id"
  type        = string
}

variable "app_name" {
  description = "Application name, used for resource labelling"
  type        = string
  default     = "growthplug-care-tenant"
}

variable "custom_domain" {
  description = "Custom domain for this site. Leave empty to skip the mapping."
  type        = string
  default     = ""
}

resource "google_project_service" "firebase" {
  service            = "firebase.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "firebasehosting" {
  service            = "firebasehosting.googleapis.com"
  disable_on_destroy = false
}

resource "google_firebase_hosting_custom_domain" "tenant_domain" {
  count         = var.custom_domain == "" ? 0 : 1
  provider      = google-beta
  project       = var.project_id
  site_id       = var.hosting_site_id
  custom_domain = var.custom_domain

  depends_on = [google_project_service.firebasehosting]
}

output "hosting_site_id" {
  value = var.hosting_site_id
}

output "hosting_url" {
  value = "https://${var.hosting_site_id}.web.app"
}

output "project_id" {
  value = var.project_id
}
