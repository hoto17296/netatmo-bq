# Export GOOGLE_APPLICATION_CREDENTIALS for the active gcloud service account.
# Usage (bash): source scripts/env.sh

if ! (return 0 2>/dev/null); then
  echo "This script must be sourced: source $0" >&2
  exit 1
fi

_export_google_credentials() {
  local account config_dir key_file

  account="$(gcloud config get-value account 2>/dev/null)"
  if [ -z "$account" ]; then
    echo "No active gcloud account. Run 'gcloud auth activate-service-account' first." >&2
    return 1
  fi

  # gcloud stores a copy of the service account credentials here on activation
  config_dir="$(gcloud info --format='value(config.paths.global_config_dir)')"
  key_file="$config_dir/legacy_credentials/$account/adc.json"
  if [ ! -f "$key_file" ]; then
    echo "Credentials not found: $key_file" >&2
    return 1
  fi

  export GOOGLE_APPLICATION_CREDENTIALS="$key_file"
  echo "Exported GOOGLE_APPLICATION_CREDENTIALS for $account"
}

_export_google_credentials
