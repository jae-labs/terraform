#!/usr/bin/env bash
# Sourced by Spacelift before_init so PATH and exported credentials persist.
# Avoid mutating global shell flags (set -euo pipefail) in the runner shell.

if [ -f ".terraform-version" ]; then
  REPO_ROOT="$PWD"
elif [ -f "../.terraform-version" ]; then
  REPO_ROOT="$(cd .. && pwd)"
else
  REPO_ROOT="$PWD"
fi

TF_VERSION="$(tr -d '[:space:]' < "${REPO_ROOT}/.terraform-version" 2>/dev/null || echo "1.15.5")"
TF_BIN_DIR="/tmp/spacelift-tf-${TF_VERSION}"

if [ ! -x "${TF_BIN_DIR}/terraform" ]; then
  mkdir -p "${TF_BIN_DIR}" || return 1
  ARCH="$(uname -m)"
  case "${ARCH}" in
    x86_64|amd64) TF_ARCH="amd64" ;;
    aarch64|arm64) TF_ARCH="arm64" ;;
    *) echo "Unsupported architecture: ${ARCH}" >&2; return 1 ;;
  esac

  ZIP_NAME="terraform_${TF_VERSION}_linux_${TF_ARCH}.zip"
  SUMS_NAME="terraform_${TF_VERSION}_SHA256SUMS"
  BASE_URL="https://releases.hashicorp.com/terraform/${TF_VERSION}"

  curl -fsSL "${BASE_URL}/${ZIP_NAME}" -o "/tmp/${ZIP_NAME}" || return 1
  curl -fsSL "${BASE_URL}/${SUMS_NAME}" -o "/tmp/${SUMS_NAME}" || return 1
  (cd /tmp && grep " ${ZIP_NAME}\$" "${SUMS_NAME}" | sha256sum -c - >/dev/null) || return 1
  unzip -qo "/tmp/${ZIP_NAME}" -d "${TF_BIN_DIR}" || return 1
  rm -f "/tmp/${ZIP_NAME}" "/tmp/${SUMS_NAME}"
fi

export PATH="${TF_BIN_DIR}:${PATH}"
terraform version || return 1

if [ -z "${DOPPLER_TOKEN:-}" ]; then
  echo "DOPPLER_TOKEN is not set" >&2
  return 1
fi

STACK_DIR="$(basename "$PWD")"

_doppler_exports="$(
  STACK_DIR="${STACK_DIR}" python3 -c '
import json, os, pathlib, shlex, urllib.request

tok = os.environ["DOPPLER_TOKEN"]
stack_dir = os.environ["STACK_DIR"]

req = urllib.request.Request(
    "https://api.doppler.com/v3/configs/config/secrets/download?format=json",
    headers={"Authorization": f"Bearer {tok}"},
)
with urllib.request.urlopen(req, timeout=20) as resp:
    secrets = json.load(resp)

allowed_by_stack = {
    "cloudflare": {"CLOUDFLARE_API_TOKEN", "CLOUDFLARE_ACCOUNT_ID"},
    "doppler": {"DOPPLER_TOKEN"},
    "github": {"GH_TOKEN"},
    "honeycomb": {"HONEYCOMB_API_KEY"},
    "launchdarkly": {"LAUNCHDARKLY_ACCESS_TOKEN"},
    "oci": {
        "OCI_TENANCY_OCID",
        "OCI_USER_OCID",
        "OCI_FINGERPRINT",
        "OCI_REGION",
        "OCI_PRIVATE_KEY",
        "TF_VAR_OCI_AVAILABILITY_DOMAIN",
        "TF_VAR_OCI_COMPARTMENT_OCID",
        "TF_VAR_OCI_SSH_AUTHORIZED_KEYS",
        "TF_VAR_SSH_INGRESS_CIDR",
        "TF_VAR_TAILSCALE_AUTH_KEY",
    },
    "sentry": {"SENTRY_AUTH_TOKEN"},
    "supabase": {"SUPABASE_ACCESS_TOKEN"},
    "tailscale": {"TAILSCALE_API_KEY"},
}

allowed = allowed_by_stack.get(stack_dir)
if allowed is None:
    raise SystemExit(f"Unknown stack directory: {stack_dir}")

for k in sorted(allowed):
    v = secrets.get(k)
    if v is None:
        continue
    if k == "OCI_PRIVATE_KEY":
        key_path = pathlib.Path("/tmp/oci_private_key.pem")
        key_path.write_text(str(v) + ("\n" if not str(v).endswith("\n") else ""))
        key_path.chmod(0o600)
        print(f"export OCI_PRIVATE_KEY_PATH={shlex.quote(str(key_path))}")
        continue
    if k == "GH_TOKEN":
        print(f"export GITHUB_TOKEN={shlex.quote(str(v))}")
        continue
    if k.startswith("TF_VAR_"):
        lower_k = "TF_VAR_" + k[len("TF_VAR_"):].lower()
        print(f"export {lower_k}={shlex.quote(str(v))}")
        continue
    print(f"export {k}={shlex.quote(str(v))}")

if stack_dir != "doppler":
    print("unset DOPPLER_TOKEN")
'
)" || return 1

eval "${_doppler_exports}" || return 1
unset _doppler_exports STACK_DIR
