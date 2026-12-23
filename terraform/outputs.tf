output "project_id" {
  value = var.project_id
}

output "location" {
  value = var.location
}

output "job_name" {
  value = google_cloud_run_v2_job.ingest.name
}

output "image_repository" {
  value = local.image_repository
}

output "build_service_account" {
  value = google_service_account.build.id
}
