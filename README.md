# Terraform

<p align="center">
  <a href="https://github.com/jae-labs/terraform/actions/workflows/ci.yml"><img src="https://github.com/jae-labs/terraform/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/jae-labs/terraform" alt="License"></a>
  <a href="https://github.com/jae-labs/terraform/issues"><img src="https://img.shields.io/github/issues/jae-labs/terraform" alt="GitHub issues"></a>
  <a href="https://github.com/jae-labs/terraform/stargazers"><img src="https://img.shields.io/github/stars/jae-labs/terraform" alt="GitHub stars"></a>
  <a href="https://github.com/jae-labs/terraform/network"><img src="https://img.shields.io/github/forks/jae-labs/terraform" alt="GitHub forks"></a>
  <a href="https://spacelift.io"><img src="https://img.shields.io/badge/Spacelift-7036FF" alt="Spacelift"></a>
  <a href="https://developer.hashicorp.com/terraform"><img src="https://img.shields.io/badge/Terraform-844FBA?logo=terraform&logoColor=white" alt="Terraform"></a>
  <a href="https://buymeacoffee.com/luiz1361"><img src="https://img.shields.io/badge/Buy%20Me%20A%20Coffee-donate-orange.svg?logo=buymeacoffee" alt="Buy Me A Coffee"></a>
</p>

This repository is the source of truth for all `jae-labs` infrastructure as code. It manages GitHub organization config, Cloudflare DNS and Pages, Doppler secrets infrastructure, Honeycomb datasets, LaunchDarkly projects and environments, OCI infrastructure, Sentry organization/project config, Supabase project settings, and Tailscale preferences/ACLs. Changes are split by provider root, validated in GitHub Actions and Spacelift on pull requests, and auto-applied by Spacelift on merge to `main`.

Each provider root declares its Terraform and provider constraints in `terraform.tf` (for example,
[`github/terraform.tf`](github/terraform.tf)). Resolved provider versions are in that root’s `.terraform.lock.hcl`.

<table align="center">
  <tr>
    <td align="center" valign="middle" width="110" height="110">
      <a href="https://github.com">
        <img src="https://cdn.simpleicons.org/github/000000?dark=ffffff" width="48" height="48" alt="GitHub" /><br />
        <sub><b>GitHub</b></sub>
      </a>
    </td>
    <td align="center" valign="middle" width="110" height="110">
      <a href="https://cloudflare.com">
        <img src="https://cdn.simpleicons.org/cloudflare/F38020" width="48" height="48" alt="Cloudflare" /><br />
        <sub><b>Cloudflare</b></sub>
      </a>
    </td>
    <td align="center" valign="middle" width="110" height="110">
      <a href="https://doppler.com">
        <img src="https://cdn.jsdelivr.net/gh/selfhst/icons/svg/doppler.svg" width="48" height="48" alt="Doppler" /><br />
        <sub><b>Doppler</b></sub>
      </a>
    </td>
    <td align="center" valign="middle" width="110" height="110">
      <a href="https://oracle.com">
        <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/oracle/oracle-original.svg" width="48" height="48" alt="OCI" /><br />
        <sub><b>OCI</b></sub>
      </a>
    </td>
    <td align="center" valign="middle" width="110" height="110">
      <a href="https://sentry.io">
        <img src="https://cdn.simpleicons.org/sentry/362D59?dark=ffffff" width="48" height="48" alt="Sentry" /><br />
        <sub><b>Sentry</b></sub>
      </a>
    </td>
  </tr>
  <tr>
    <td align="center" valign="middle" width="110" height="110">
      <a href="https://tailscale.com">
        <img src="https://cdn.simpleicons.org/tailscale/5A4099?dark=ffffff" width="48" height="48" alt="Tailscale" /><br />
        <sub><b>Tailscale</b></sub>
      </a>
    </td>
    <td align="center" valign="middle" width="110" height="110">
      <a href="https://honeycomb.io">
        <img src="https://www.vectorlogo.zone/logos/honeycombio/honeycombio-icon.svg" width="48" height="48" alt="Honeycomb" /><br />
        <sub><b>Honeycomb</b></sub>
      </a>
    </td>
    <td align="center" valign="middle" width="110" height="110">
      <a href="https://supabase.com">
        <img src="https://cdn.simpleicons.org/supabase/3ECF8E" width="48" height="48" alt="Supabase" /><br />
        <sub><b>Supabase</b></sub>
      </a>
    </td>
    <td align="center" valign="middle" width="110" height="110">
      <a href="https://launchdarkly.com">
        <img src="https://api.iconify.design/logos/launchdarkly-icon.svg" width="48" height="48" alt="LaunchDarkly" /><br />
        <sub><b>LaunchDarkly</b></sub>
      </a>
    </td>
    <td align="center" valign="middle" width="110" height="110">
      <a href="https://spacelift.io">
        <img src="https://spacelift.io/favicons/apple-touch-icon.png" width="48" height="48" alt="Spacelift" /><br />
        <sub><b>Spacelift</b></sub>
      </a>
    </td>
  </tr>
</table>

## Stack

- **IaC:** Terraform (`>= 1.5`), TFLint
- **Execution & State:** Spacelift (per-root remote state, PR plans, auto-apply on `main`)
- **Edge Runtime:** Cloudflare Workers (tested offline with Node.js)

## Project Structure

| Path | Purpose |
|---|---|
| `github/` | Org settings, members, teams, repositories, environments, branch protection |
| `cloudflare/` | Zones, DNS records, account members, Workers KV, Pages projects/domains |
| `doppler/` | Projects, environments, groups, access grants |
| `oci/` | OCI resource-shaped config: VCNs, subnets, security lists, NSGs, instances, object storage |
| `sentry/` | Sentry organization, teams, projects, client keys |
| `tailscale/` | Tailscale MagicDNS, nameservers, search paths, global preferences, and ACL policies |
| `honeycomb/` | Honeycomb datasets, derived columns, queries, annotations, and boards |
| `supabase/` | Supabase project settings (API, Auth, Database, Network, Pooler, Storage) |
| `launchdarkly/` | LaunchDarkly projects and environments |
| `tests/` | Offline Node.js contract tests for the Cloudflare media Worker |

## How it works

- Each provider root is flat, self-contained, and has isolated Terraform state managed by Spacelift.
- GitHub Actions runs format, lint, validation, and offline Worker tests on pull requests.
- Spacelift runs plans on pull requests and auto-applies affected stacks on merge to `main`.

## Quick Start

Edit the target provider root, run local checks, and open a pull request so Spacelift plans the change and auto-applies on merge to `main`:

```bash
make ci
```

## Local checks

Run `make ci` with Terraform, TFLint and the pinned Node version. Use `make lint` for Terraform checks, `make test` for offline Worker tests and `make fmt` to apply formatting. Provider validation and plans run separately.

## Contributing

See [CONTRIBUTING.md](https://github.com/jae-labs/terraform?tab=contributing-ov-file).

## Agent Notes

See [AGENTS.md](AGENTS.md).

## License

See [LICENSE](LICENSE).

## Star History

[![Star History Chart](https://api.star-history.com/svg?repos=jae-labs/terraform&type=date&legend=top-left)](https://www.star-history.com/#jae-labs/terraform&type=date&legend=top-left)
