locals {
  honeycomb_team        = "jae"
  honeycomb_environment = "prod"
  # Slack channel for CI alerts (channel ID is not a secret).
  ci_alerts_slack_channel = "C0B9Q69G6PL"

  datasets = {
    "gha-builds" = {
      name             = "gha-builds"
      description      = "GitHub Actions build telemetry"
      delete_protected = true
    }
  }
}
