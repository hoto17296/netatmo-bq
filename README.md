# Netatmo BQ
Ingest Netatmo Weather Station data into Google BigQuery.

```
Cloud Scheduler (daily at 04:17 JST) -> Cloud Run job -> BigQuery (netatmo.indoor)
                                            |
                                            +-- Netatmo API
                                            +-- Secret Manager (client secret, refresh token)
```

- `job/`: Ingest job (TypeScript / Bun)
- `terraform/`: Google Cloud resources
- `scripts/`: Helper scripts

## Setup
Run the commands from the repository root.

### 1. Google Cloud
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

### 2. Netatmo
1. Create an app on [Netatmo Connect](https://dev.netatmo.com/)
2. Generate a token with the `read_station` scope, and note the refresh token

### 3. Create resources
1. Create `terraform/terraform.tfvars` file
    ```
    project_id        = "{PROJECT_ID}"
    netatmo_client_id = "{CLIENT_ID}"
    netatmo_device_id = "{MAC_ADDRESS}"  # indoor main module
    alert_email       = "{EMAIL_ADDRESS}"  # notified when the job fails
    # location        = "us-central1"    # optional, single region (default: asia-northeast1)
    ```
2. Apply (if it fails right after the APIs are enabled, wait a few minutes and retry)
    ```console
    $ source scripts/env.sh  # export GOOGLE_APPLICATION_CREDENTIALS
    $ terraform -chdir=terraform init
    $ terraform -chdir=terraform apply
    ```
3. Register the secrets (paste the value and press Enter; it is not echoed)
    ```console
    $ read -rs V && printf %s "$V" | gcloud secrets versions add netatmo-client-secret --data-file=-; unset V
    $ read -rs V && printf %s "$V" | gcloud secrets versions add netatmo-refresh-token --data-file=-; unset V
    ```

The Terraform state is stored locally in `terraform/terraform.tfstate` and is not committed.

### 4. Deploy the job
```console
$ scripts/deploy.sh
```

Terraform does not manage the image, so run this again whenever `job/` is changed.

## Operation
Each run calls the Netatmo `getmeasure` API once and appends up to 1024 measurements (about 3.5 days) that follow the latest `ts` in the table.

- Failed runs are not retried. An email is sent to `alert_email`, and later runs catch up from where the data ends.
- If the table is empty, the job starts from about 3.5 days ago. To import older data, do it before the first run, because the job never goes back before the latest `ts`.
- Do not run the job concurrently. Rows are appended without checking for duplicates.
- The refresh token in Secret Manager is updated by the job when Netatmo issues a new one.
- The schedule is not listed in the triggers of the Cloud Run console. See Cloud Scheduler instead.

Run the job manually:
```console
$ gcloud run jobs execute netatmo-ingest --region=asia-northeast1 --wait
```

## Development
```console
$ cd job
$ bun install
$ bun run typecheck
$ bun test
```
