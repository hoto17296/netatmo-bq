#!/usr/bin/env bash
# Build the job image with Cloud Build and deploy it to the Cloud Run job.
set -euo pipefail
cd "$(dirname "$0")/.."

output() { terraform -chdir=terraform output -raw "$1"; }

project="$(output project_id)"
location="$(output location)"
job="$(output job_name)"
build_sa="$(output build_service_account)"
image="$(output image_repository)/ingest:$(date -u +%Y%m%d-%H%M%S)"

gcloud builds submit job \
  --project="$project" \
  --config=job/cloudbuild.yaml \
  --substitutions="_IMAGE=$image" \
  --service-account="$build_sa"

gcloud run jobs update "$job" --project="$project" --region="$location" --image="$image"
