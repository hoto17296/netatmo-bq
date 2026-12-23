variable "project_id" {
  description = "Google Cloud project ID"
  type        = string
}

variable "location" {
  description = "Location for all resources (changing this recreates them, including the BigQuery dataset)"
  type        = string
  default     = "asia-northeast1"
}

variable "netatmo_client_id" {
  description = "Client ID of the Netatmo app"
  type        = string
}

variable "netatmo_device_id" {
  description = "MAC address of the indoor main module (e.g. 70:ee:50:xx:xx:xx)"
  type        = string
}

variable "alert_email" {
  description = "Email address to notify when the ingest fails"
  type        = string
}
