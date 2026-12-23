# Only the containers are managed here. Values are registered with gcloud
# so that they are not stored in the Terraform state.
resource "google_secret_manager_secret" "netatmo" {
  for_each = toset(["netatmo-client-secret", "netatmo-refresh-token"])

  secret_id = each.value

  replication {
    user_managed {
      replicas {
        location = var.location
      }
    }
  }

  depends_on = [google_project_service.this]
}
