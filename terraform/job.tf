locals {
  image_repository = "${var.location}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.netatmo.repository_id}"
}

resource "google_artifact_registry_repository" "netatmo" {
  repository_id = "netatmo"
  location      = var.location
  format        = "DOCKER"

  depends_on = [google_project_service.this]
}

resource "google_cloud_run_v2_job" "ingest" {
  name                = "netatmo-ingest"
  location            = var.location
  deletion_protection = false

  template {
    template {
      service_account = google_service_account.job.email
      timeout         = "300s"
      # A failed run is caught up by the next scheduled run
      max_retries = 0

      containers {
        # Placeholder for the first apply. scripts/deploy.sh sets the actual image.
        image = "us-docker.pkg.dev/cloudrun/container/job:latest"

        dynamic "env" {
          for_each = {
            NETATMO_CLIENT_ID          = var.netatmo_client_id
            NETATMO_DEVICE_ID          = var.netatmo_device_id
            NETATMO_CLIENT_SECRET_NAME = google_secret_manager_secret.netatmo["netatmo-client-secret"].id
            NETATMO_REFRESH_TOKEN_NAME = google_secret_manager_secret.netatmo["netatmo-refresh-token"].id
            BIGQUERY_TABLE             = "${var.project_id}.${google_bigquery_table.indoor.dataset_id}.${google_bigquery_table.indoor.table_id}"
            BIGQUERY_LOCATION          = google_bigquery_dataset.netatmo.location
          }
          content {
            name  = env.key
            value = env.value
          }
        }
      }
    }
  }

  lifecycle {
    ignore_changes = [
      client,
      client_version,
      template[0].template[0].containers[0].image,
    ]
  }

  depends_on = [google_project_service.this]
}

resource "google_cloud_scheduler_job" "ingest" {
  name      = "netatmo-ingest"
  region    = var.location
  schedule  = "17 4 * * *"
  time_zone = "Asia/Tokyo"

  http_target {
    http_method = "POST"
    uri         = "https://run.googleapis.com/v2/${google_cloud_run_v2_job.ingest.id}:run"

    oauth_token {
      service_account_email = google_service_account.scheduler.email
    }
  }

  depends_on = [google_project_service.this]
}
