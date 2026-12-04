output "cluster_name" { value = module.gke.name }
output "artifact_registry" { value = "${var.region}-docker.pkg.dev/${var.project_id}/apps" }
output "cloud_run_url" { value = google_cloud_run_v2_service.api.uri }
output "agent_sa" { value = google_service_account.agent.email }
