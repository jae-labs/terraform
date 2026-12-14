# AGENTS.md

## Overview

Infrastructure-as-Code repository for `jae-labs`, organized into flat, independent Terraform provider roots (`cloudflare/`, `doppler/`, `github/`, `honeycomb/`, `launchdarkly/`, `oci/`, `sentry/`, `supabase/`, `tailscale/`). Each provider root has its own Spacelift stack (`terraform-<provider>`) with Spacelift-managed state. Pull requests trigger proposed plans in Spacelift, and merges to `main` trigger auto-applies for only the affected provider root.

## Commands

```bash
lefthook install                     # Install local Git hooks (lefthook.yml)
lefthook run pre-commit              # Run local format, lint, and secrets checks
make ci                              # Run repo-level CI validation
cd <provider> && spacectl stack local-preview
```

## Agent Workflow & Rules

- **Plan only, never apply locally**: Run `spacectl stack local-preview` for verification. Applies happen automatically in Spacelift on merge to `main`.
- **Keep backend-free roots**: Do not add a `backend` block to `<provider>/terraform.tf`; Spacelift manages remote state and injects the HTTP backend at runtime.
- **Keep changes scoped**: Edit only the provider root(s) the task requires; avoid cross-root drive-by changes.
- **Ask before acting on ambiguity**: If a request is unclear, destructive, or changes a schema-managed `locals.tf` key/path, stop and ask.

## Adding a New Provider

When adding a new provider root `<provider>/`, follow this checklist end to end:

1. **Create the flat provider root** (`<provider>/`):
   - `terraform.tf`: `required_version = ">= 1.5"` and pinned `required_providers` (no `backend` block; Spacelift manages state).
   - `providers.tf`: minimal provider block reading credentials from environment variables (no hardcoded tokens).
   - `locals.tf`: declarative configuration maps (omit secrets such as OAuth client secrets or DB passwords).
   - `main.tf`: resources plus `import` blocks when adopting existing infrastructure. Aim for a clean zero-diff import (`0 to change`) before modifying attributes.
2. **Lock both macOS and Linux checksums** (Spacelift and CI run on `linux_amd64` with `-lockfile=readonly`):

   ```bash
   cd <provider>
   terraform init -backend=false -input=false
   terraform providers lock -platform=linux_amd64 -platform=darwin_arm64
   ```

   Verify `.terraform.lock.hcl` contains both `h1:` hashes (macOS and Linux). Missing the `linux_amd64` `h1:` hash causes CI/Spacelift runs to fail with `Error: Required plugins are not installed`.
3. **Create the Spacelift stack (`terraform-<provider>`)**:
   - Connect it to `jae-labs/terraform` (`GitHub` integration, branch `main`, `projectRoot = "<provider>"`, `autodeploy = true`, `localPreviewEnabled = true`).
   - Enable Spacelift-managed state (and upload any initial `.tfstate` if adopting existing resources).
   - Attach the `doppler-prd` context so `.spacelift/before_init.sh` can fetch the provider token from Doppler (and ensure any new token/variable mappings are present in `.spacelift/before_init.sh`).
4. **Wire `<provider>` into this repo**:
   - `.github/workflows/ci.yml` (`modules`), and `.github/dependabot.yml` (`/<provider>`).
   - `README.md`: icon table (**keep the grid balanced** and verify external icon URLs return HTTP 200), "What this repo manages", Prerequisites, Quick Start, and Validation loop.
   - `AGENTS.md`: provider roots list in Overview.
5. **Verify locally before opening the PR**:
   - `terraform fmt -check -recursive <provider>`
   - `terraform -chdir=<provider> init -backend=false && terraform -chdir=<provider> validate`
   - `tflint --chdir=<provider> --config="$PWD/.tflint.hcl"`
   - `gitleaks detect --no-git --source <provider> --redact`
   - `cd <provider> && spacectl stack local-preview`
   - Note: `CI Gate` is required on `main`; also inspect the Spacelift PR run summary before merging.

## Testing

Follow the [JAE Labs testing guidelines](https://github.com/jae-labs/.github/blob/main/AGENTS.md#testing).

- Use the Node version pinned in `.nvmrc` and run `make test-worker` for the media Worker's offline download, request, and cache policy contracts. This also runs in `make ci`; no infrastructure credentials or deploy required.

## Engineering Principles & Org Standards

Follow the shared JAE Labs [engineering principles](https://github.com/jae-labs/.github/blob/main/AGENTS.md#engineering-principles), [CI and security](https://github.com/jae-labs/.github/blob/main/AGENTS.md#ci-and-security), [dependencies and releases](https://github.com/jae-labs/.github/blob/main/AGENTS.md#dependencies-and-releases), and [pull request rules](https://github.com/jae-labs/.github/blob/main/AGENTS.md#pull-requests).
