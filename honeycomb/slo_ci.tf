# One completed CI attempt per explicit workflow event. Job roots, cancelled
# attempts and workflows that never start are not part of these objectives.
locals {
  ci_observed_population = <<-EOT
    AND(
      EQUALS($ci.signal, "workflow"),
      OR(EQUALS($ci.workflow.result, "success"), EQUALS($ci.workflow.result, "failure"), EQUALS($ci.workflow.result, "timed_out")),
      EXISTS($ci.workflow.elapsed_ms),
      $ci.workflow.elapsed_ms >= 0
    )
  EOT
  ci_observed_objectives = {
    success = {
      name        = "CI Success (observed)"
      target      = 99
      description = "Completed CI attempts with a successful conclusion."
      condition   = "EQUALS($ci.workflow.result, \"success\")"
    }
    speed = {
      name        = "CI Speed (observed)"
      target      = 95
      description = "Completed CI attempts within ten minutes, regardless of verdict."
      condition   = "$ci.workflow.elapsed_ms <= 600000"
    }
  }
}

# SLI aliases are versioned (.v1): bump the alias on expression change,
# never edit an expression in place (it rewrites history semantics).
resource "honeycombio_derived_column" "ci_observed" {
  for_each    = local.ci_observed_objectives
  dataset     = honeycombio_dataset.datasets["gha-builds"].name
  alias       = "sli.ci.observed.${each.key}.v1"
  description = each.value.description
  expression  = "IF(${trimspace(local.ci_observed_population)}, ${each.value.condition}, null)"
}

resource "honeycombio_slo" "ci_observed" {
  for_each          = local.ci_observed_objectives
  name              = each.value.name
  description       = "${each.value.description} Only emitted attempts; no events is not evidence of health."
  datasets          = [honeycombio_dataset.datasets["gha-builds"].name]
  sli               = honeycombio_derived_column.ci_observed[each.key].alias
  target_percentage = each.value.target
  time_period       = 28
  tags              = { area = "ci", dataset = "gha-builds" }
}

resource "honeycombio_slack_recipient" "ci_alerts" {
  channel = local.ci_alerts_slack_channel
}

resource "honeycombio_burn_alert" "ci_observed" {
  for_each           = honeycombio_slo.ci_observed
  slo_id             = each.value.id
  alert_type         = "exhaustion_time"
  exhaustion_minutes = 480
  description        = "Observed CI budget projected to exhaust in eight hours. Inspect CI job diagnostics and source runs."

  recipient {
    id = honeycombio_slack_recipient.ci_alerts.id
  }
}

# Single outcome definition for job and workflow events. Use this instead of
# re-deriving success/failure/cancelled from job.status / ci.workflow.result.
resource "honeycombio_derived_column" "ci_outcome_class" {
  dataset     = honeycombio_dataset.datasets["gha-builds"].name
  alias       = "ci.outcome_class"
  description = "Normalized CI outcome: success, failure, cancelled, timed_out or other."
  expression  = <<-EOT
    IF(EQUALS($ci.signal, "workflow"), $ci.workflow.result, $job.status)
  EOT
}

# Marker type for deploy / telemetry-change annotations. Producers emit
# markers of this type; Terraform only owns the setting (color/name).
resource "honeycombio_marker_setting" "ci_change" {
  dataset = honeycombio_dataset.datasets["gha-builds"].name
  type    = "ci-change"
  color   = "#5fd75f"
}

# P95 workflow duration regression trigger (observed attempts, 1h window).
data "honeycombio_query_specification" "ci_workflow_p95" {
  calculation {
    op     = "P95"
    column = "ci.workflow.elapsed_ms"
  }
  filter {
    column = "ci.signal"
    op     = "="
    value  = "workflow"
  }
  filter {
    column = "ci.workflow.result"
    op     = "in"
    value  = "success,failure,timed_out"
  }
  time_range = 3600
}

resource "honeycombio_trigger" "ci_workflow_p95" {
  name        = "CI workflow P95 over 10 minutes (observed)"
  description = "P95 elapsed time of observed completed workflow attempts exceeded ten minutes over the last hour. Inspect CI Reliability board and source runs."
  dataset     = honeycombio_dataset.datasets["gha-builds"].name
  query_json  = data.honeycombio_query_specification.ci_workflow_p95.json
  frequency   = 900
  alert_type  = "on_change"
  tags        = { area = "ci", dataset = "gha-builds" }

  threshold {
    op    = ">"
    value = 600000
  }

  recipient {
    id = honeycombio_slack_recipient.ci_alerts.id
  }
}
