variable "project_id" {
  description = "Google Cloud project ID"
  type        = string
}

variable "location" {
  description = "Location for all resources (changing this recreates them, including the BigQuery dataset)"
  type        = string
  default     = "asia-northeast1"
}
