# Cloud Run job
resource "google_service_account" "job" {
  account_id   = "netatmo-job"
  display_name = "Netatmo ingest job"

  depends_on = [google_project_service.this]
}

resource "google_secret_manager_secret_iam_member" "job_accessor" {
  for_each = google_secret_manager_secret.netatmo

  secret_id = each.value.id
  role      = "roles/secretmanager.secretAccessor"
  member    = google_service_account.job.member
}

# Required to save rotated refresh tokens and destroy the old ones
resource "google_secret_manager_secret_iam_member" "job_version_manager" {
  secret_id = google_secret_manager_secret.netatmo["netatmo-refresh-token"].id
  role      = "roles/secretmanager.secretVersionManager"
  member    = google_service_account.job.member
}

resource "google_bigquery_table_iam_member" "job_data_editor" {
  dataset_id = google_bigquery_table.indoor.dataset_id
  table_id   = google_bigquery_table.indoor.table_id
  role       = "roles/bigquery.dataEditor"
  member     = google_service_account.job.member
}

resource "google_project_iam_member" "job_bigquery_user" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = google_service_account.job.member
}

# Cloud Scheduler
resource "google_service_account" "scheduler" {
  account_id   = "netatmo-scheduler"
  display_name = "Netatmo ingest scheduler"

  depends_on = [google_project_service.this]
}

resource "google_cloud_run_v2_job_iam_member" "scheduler_invoker" {
  name     = google_cloud_run_v2_job.ingest.name
  location = google_cloud_run_v2_job.ingest.location
  role     = "roles/run.invoker"
  member   = google_service_account.scheduler.member
}

# Cloud Build (used by scripts/deploy.sh)
resource "google_service_account" "build" {
  account_id   = "netatmo-build"
  display_name = "Netatmo image build"

  depends_on = [google_project_service.this]
}

resource "google_project_iam_member" "build_builder" {
  project = var.project_id
  role    = "roles/cloudbuild.builds.builder"
  member  = google_service_account.build.member
}
