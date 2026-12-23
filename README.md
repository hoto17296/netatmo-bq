# Netatmo BQ
Ingest Netatmo Weather Station data into Google BigQuery.

## Setup
1. Create new Google Cloud Project
2. Create Service Account and assign the `roles/admin` role
3. Create Service Account Key (JSON) and download key file
4. Open this repository in Dev Containers
5. Activate Service Account
    ```console
    $ gcloud auth activate-service-account --key-file={KEY_FILE_PATH} --project={PROJECT_ID}
    ```
6. Enable Cloud Resource Manager API
    ```console
    $ gcloud services enable cloudresourcemanager.googleapis.com
    ```
7. Crete `terraform/terraform.tfvars` file
    ```
    project_id = "{PROJECT_ID}"
    ```