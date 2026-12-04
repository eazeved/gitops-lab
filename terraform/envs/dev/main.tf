locals {
  labels = { env = "dev", team = "platform", cost-center = "lab" }
}

module "network" {
  source     = "../../modules/network"
  project_id = var.project_id
  region     = var.region
  name       = "dev"
}

module "gke" {
  source     = "../../modules/gke"
  project_id = var.project_id
  region     = var.region
  name       = "dev"
  network    = module.network.network
  subnetwork = module.network.subnetwork
  labels     = local.labels
}

resource "google_artifact_registry_repository" "apps" {
  location      = var.region
  repository_id = "apps"
  format        = "DOCKER"
  labels        = local.labels
}

resource "google_storage_bucket" "reports" {
  name                        = "${var.project_id}-reports"
  location                    = var.region
  uniform_bucket_level_access = true
  force_destroy               = true
  labels                      = local.labels
}

resource "google_service_account" "api" {
  account_id   = "api-runtime"
  display_name = "API runtime (Cloud Run)"
}

resource "google_cloud_run_v2_service" "api" {
  name                = "api"
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false
  labels              = local.labels

  template {
    service_account = google_service_account.api.email
    scaling {
      min_instance_count = 0
      max_instance_count = 3
    }
    containers {
      image = var.cloudrun_image
      ports { container_port = 8080 }
      resources {
        limits   = { cpu = "1", memory = "256Mi" }
        cpu_idle = true
      }
    }
  }
}

resource "google_service_account" "agent" {
  account_id   = "sre-copilot"
  display_name = "SRE Copilot (agente IA)"
}

resource "google_project_iam_member" "agent_roles" {
  for_each = toset([
    "roles/aiplatform.user",
    "roles/monitoring.viewer",
    "roles/logging.viewer",
    "roles/container.viewer",
    "roles/container.clusterViewer",
  ])
  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.agent.email}"
}

resource "google_storage_bucket_iam_member" "agent_reports" {
  bucket = google_storage_bucket.reports.name
  role   = "roles/storage.objectCreator"
  member = "serviceAccount:${google_service_account.agent.email}"
}

resource "google_secret_manager_secret" "perplexity" {
  secret_id = "perplexity-api-key"
  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_iam_member" "agent_secret" {
  secret_id = google_secret_manager_secret.perplexity.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.agent.email}"
}

resource "google_pubsub_topic" "alerts" {
  name = "alerts-topic"
}

resource "google_service_account" "pubsub_invoker" {
  account_id   = "pubsub-invoker"
  display_name = "Pub/Sub push invoker"
}
