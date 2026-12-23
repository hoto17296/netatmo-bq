resource "google_monitoring_notification_channel" "email" {
  display_name = "Netatmo ingest alerts"
  type         = "email"

  labels = {
    email_address = var.alert_email
  }
}

# Covers both failed executions and failures of Cloud Scheduler to start the job
resource "google_monitoring_alert_policy" "ingest_failed" {
  display_name = "Netatmo ingest failed"
  combiner     = "OR"

  conditions {
    display_name = "Error log from the job or its scheduler"

    condition_matched_log {
      filter = <<-EOT
        severity>=ERROR AND (
          (resource.type="cloud_run_job" AND resource.labels.job_name="${google_cloud_run_v2_job.ingest.name}")
          OR
          (resource.type="cloud_scheduler_job" AND resource.labels.job_id="${google_cloud_scheduler_job.ingest.name}")
        )
      EOT
    }
  }

  alert_strategy {
    notification_rate_limit {
      period = "3600s"
    }
    auto_close = "86400s"
  }

  notification_channels = [google_monitoring_notification_channel.email.id]

  documentation {
    content = "The Netatmo ingest failed. Check the logs of the Cloud Run job `${google_cloud_run_v2_job.ingest.name}`. A single failure needs no recovery, because later runs catch up."
  }
}
