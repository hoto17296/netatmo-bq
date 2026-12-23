resource "google_bigquery_dataset" "netatmo" {
  dataset_id  = "netatmo"
  description = "Netatmo Weather Station data"
  location    = var.location
}

resource "google_bigquery_table" "indoor" {
  dataset_id          = google_bigquery_dataset.netatmo.dataset_id
  table_id            = "indoor"
  description         = "Measurements from the indoor module"
  deletion_protection = true

  schema = jsonencode([
    { name = "ts", type = "TIMESTAMP", mode = "REQUIRED" },
    { name = "temperature", type = "FLOAT", mode = "NULLABLE" },
    { name = "co2", type = "INTEGER", mode = "NULLABLE" },
    { name = "humidity", type = "INTEGER", mode = "NULLABLE" },
    { name = "pressure", type = "FLOAT", mode = "NULLABLE" },
    { name = "noise", type = "INTEGER", mode = "NULLABLE" },
  ])
}
