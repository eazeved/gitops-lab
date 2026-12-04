data "google_project" "this" {}

# Gera o service agent do Monitoring via API (sem depender do componente gcloud beta)
resource "terraform_data" "monitoring_agent" {
  provisioner "local-exec" {
    command = <<-EOT
      set -e
      curl -sS -X POST \
        -H "Authorization: Bearer $(gcloud auth print-access-token)" \
        -H "x-goog-user-project: ${var.project_id}" \
        -H "Content-Type: application/json" -d '{}' \
        "https://serviceusage.googleapis.com/v1beta1/projects/${var.project_id}/services/monitoring.googleapis.com:generateServiceIdentity"
      echo
      sleep 20
    EOT
  }
}

resource "google_pubsub_topic_iam_member" "monitoring_publisher" {
  topic  = google_pubsub_topic.alerts.name
  role   = "roles/pubsub.publisher"
  member = "serviceAccount:service-${data.google_project.this.number}@gcp-sa-monitoring-notification.iam.gserviceaccount.com"

  depends_on = [terraform_data.monitoring_agent]
}

resource "google_monitoring_notification_channel" "pubsub" {
  display_name = "alerts -> sre-copilot"
  type         = "pubsub"
  labels       = { topic = google_pubsub_topic.alerts.id }
  depends_on   = [google_pubsub_topic_iam_member.monitoring_publisher]
}

# SLO 99.5% => orcamento de erro 0.5%. Rapido: 14.4x/5m | Lento: 6x/30m
# disable_metric_validation: a metrica so existe depois que a API e deployada e raspada
resource "google_monitoring_alert_policy" "burn_fast" {
  display_name = "API SLO burn rate rapido (14.4x)"
  combiner     = "OR"
  conditions {
    display_name = "erro 5xx > 7.2% (5m)"
    condition_prometheus_query_language {
      query                     = "sum(rate(http_requests_total{namespace=\"dev\",code=~\"5..\"}[5m])) / sum(rate(http_requests_total{namespace=\"dev\"}[5m])) > (14.4 * 0.005)"
      duration                  = "120s"
      disable_metric_validation = true
    }
  }
  notification_channels = [google_monitoring_notification_channel.pubsub.id]
  documentation {
    content   = "Burn rate rapido do SLO de 99.5% da API (namespace dev)."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "burn_slow" {
  display_name = "API SLO burn rate lento (6x)"
  combiner     = "OR"
  conditions {
    display_name = "erro 5xx > 3% (30m)"
    condition_prometheus_query_language {
      query                     = "sum(rate(http_requests_total{namespace=\"dev\",code=~\"5..\"}[30m])) / sum(rate(http_requests_total{namespace=\"dev\"}[30m])) > (6 * 0.005)"
      duration                  = "300s"
      disable_metric_validation = true
    }
  }
  notification_channels = [google_monitoring_notification_channel.pubsub.id]
}
