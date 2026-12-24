# These panels describe emitted workflow attempts, not all expected runs.
data "honeycombio_query_specification" "ci_workflow_outcomes" {
  calculation {
    op = "COUNT"
  }

  filter {
    column = "ci.signal"
    op     = "="
    value  = "workflow"
  }

  breakdowns  = ["ci.workflow.result"]
  time_range  = local.board_time_range
  granularity = 43200
}

data "honeycombio_query_specification" "ci_workflow_duration" {
  calculated_field {
    name       = "workflow_seconds"
    expression = "DIV($ci.workflow.elapsed_ms, 1000)"
  }

  calculation {
    op     = "HEATMAP"
    column = "workflow_seconds"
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

  filter {
    column = "ci.workflow.elapsed_ms"
    op     = ">="
    value  = "0"
  }

  time_range  = local.board_time_range
  granularity = 43200
}

# Population proxy: success SLI existence. Equals speed population only while
# both SLIs share the population in slo_ci.tf; revisit if they diverge.
data "honeycombio_query_specification" "ci_eligible_count" {
  calculation {
    op = "COUNT"
  }

  filter {
    column = "sli.ci.observed.success.v1"
    op     = "exists"
  }

  time_range = 2419200 # SLO rolling window: 28 days
}

data "honeycombio_query_specification" "ci_slow_workflows" {
  calculated_field {
    name       = "elapsed_min"
    expression = "DIV($ci.workflow.elapsed_ms, 60000)"
  }

  calculation {
    op = "COUNT"
  }

  calculation {
    op     = "MAX"
    column = "elapsed_min"
  }

  filter {
    column = "sli.ci.observed.speed.v1"
    op     = "="
    value  = "false"
  }

  breakdowns = ["github.repository", "ci.workflow.result", "ci.workflow.run_id", "ci.workflow.attempt"]

  order {
    op     = "MAX"
    column = "elapsed_min"
    order  = "descending"
  }

  limit      = 100
  time_range = local.board_time_range
}

data "honeycombio_query_specification" "ci_workflow_failures" {
  calculation {
    op = "COUNT"
  }

  filter {
    column = "ci.signal"
    op     = "="
    value  = "workflow"
  }

  filter {
    column = "ci.workflow.result"
    op     = "in"
    value  = "failure,timed_out"
  }

  breakdowns = ["github.repository"]
  order {
    op    = "COUNT"
    order = "descending"
  }
  limit      = 25
  time_range = local.board_time_range
}

data "honeycombio_query_specification" "ci_workflow_volume" {
  calculation {
    op = "COUNT"
  }

  filter {
    column = "ci.signal"
    op     = "="
    value  = "workflow"
  }

  time_range  = local.board_time_range
  granularity = 43200
}

data "honeycombio_query_specification" "ci_runner_start_wait" {
  calculated_field {
    name       = "created_to_start_seconds"
    expression = "DIV($ci.job.created_to_started_ms, 1000)"
  }

  calculation {
    op = "COUNT"
  }
  calculation {
    op     = "P50"
    column = "created_to_start_seconds"
  }
  calculation {
    op     = "P95"
    column = "created_to_start_seconds"
  }

  filter {
    column = "ci.signal"
    op     = "="
    value  = "job"
  }
  filter {
    column = "ci.job.created_to_started_ms"
    op     = "exists"
  }
  breakdowns = ["github.repository", "github.job", "runner.os"]
  limit      = 100
  time_range = 2419200
}

data "honeycombio_query_specification" "ci_macos_duration" {
  calculated_field {
    name       = "job_seconds"
    expression = "DIV($duration_ms, 1000)"
  }

  calculation {
    op     = "HEATMAP"
    column = "job_seconds"
  }
  filter {
    column = "trace.parent_id"
    op     = "does-not-exist"
  }
  filter {
    column = "ci.signal"
    op     = "!="
    value  = "workflow"
  }
  filter {
    column = "runner.os"
    op     = "="
    value  = "macOS"
  }
  filter {
    column = "job.status"
    op     = "exists"
  }
  time_range  = local.board_time_range
  granularity = 43200
}

locals {
  ci_reliability_queries = {
    outcomes = {
      json        = data.honeycombio_query_specification.ci_workflow_outcomes.json
      name        = "Observed workflow outcomes (7d)"
      description = "Emitted workflow attempts by result, including cancellations, in 12-hour buckets. Cancellations are excluded from both SLOs. Missing events do not prove health."
      query_style = "combo"
      chart_type  = "stacked"
    }
    duration = {
      json        = data.honeycombio_query_specification.ci_workflow_duration.json
      name        = "Observed workflow duration distribution, seconds (7d)"
      description = "Heatmap of emitted successful, failed and timed-out workflow attempts with valid elapsed time, the same population as the SLOs. Sparse buckets may be misleading."
      query_style = "graph"
      chart_type  = "default"
    }
    eligible_count = {
      json        = data.honeycombio_query_specification.ci_eligible_count.json
      name        = "SLO-eligible observed attempts (28 days)"
      description = "Count of events populated by the success SLI. Excludes cancelled and missing attempts; compare with GitHub Actions for coverage."
      query_style = "graph"
      chart_type  = "stat"
    }
    slow_workflows = {
      json        = data.honeycombio_query_specification.ci_slow_workflows.json
      name        = "Observed attempts over ten minutes (7d)"
      description = "SLO-eligible attempts exceeding ten minutes, sorted by elapsed minutes. Source run: https://github.com/<github.repository>/actions/runs/<ci.workflow.run_id>/attempts/<ci.workflow.attempt>"
      query_style = "table"
      chart_type  = "default"
    }
    failures = {
      json        = data.honeycombio_query_specification.ci_workflow_failures.json
      name        = "Failed or timed-out workflows by repository (7d)"
      description = "Observed counts, not infrastructure-failure rates. Compare with total attempts before interpreting differences."
      query_style = "graph"
      chart_type  = "cbar"
    }
    volume = {
      json        = data.honeycombio_query_specification.ci_workflow_volume.json
      name        = "Observed workflow attempts over time (7d)"
      description = "Emitted workflow events in 12-hour buckets. A quiet period can reflect either low activity or missing telemetry."
      query_style = "graph"
      chart_type  = "tsbar"
    }
    runner_start_wait = {
      json        = data.honeycombio_query_specification.ci_runner_start_wait.json
      name        = "Job creation to start, seconds (28d)"
      description = "Observed creation-to-start interval with count and P50/P95 by OS, repository and job. A waiting-time proxy, not confirmed runner queue time. Missing values and missing jobs are excluded."
      query_style = "table"
      chart_type  = "default"
    }
    macos_duration = {
      json        = data.honeycombio_query_specification.ci_macos_duration.json
      name        = "macOS job execution duration, seconds (7d)"
      description = "Emitted macOS job durations, not queue or end-to-end feedback time. OS is inferred from runner labels; sparse buckets can mislead."
      query_style = "graph"
      chart_type  = "default"
    }
  }
}

locals {
  ci_overview_positions = {
    eligible_count = { x = 8, y = 0, w = 4, h = 4 }
    outcomes       = { x = 0, y = 5, w = 12, h = 6 }
    volume         = { x = 0, y = 11, w = 6, h = 6 }
    duration       = { x = 6, y = 11, w = 6, h = 6 }
    failures       = { x = 0, y = 17, w = 6, h = 6 }
    slow_workflows = { x = 6, y = 17, w = 6, h = 6 }
  }
  ci_overview_slo_x = { success = 0, speed = 4 }
}

resource "honeycombio_query" "ci_reliability" {
  for_each = local.ci_reliability_queries

  dataset    = local.board_dataset
  query_json = each.value.json

  depends_on = [honeycombio_dataset.datasets]
}

resource "honeycombio_query_annotation" "ci_reliability" {
  for_each = local.ci_reliability_queries

  dataset     = local.board_dataset
  query_id    = honeycombio_query.ci_reliability[each.key].id
  name        = each.value.name
  description = each.value.description
}

resource "honeycombio_flexible_board" "ci_reliability" {
  name = "CI Reliability"
  tags = { area = "ci" }

  preset_filter {
    column = "github.repository"
    alias  = "Repository"
  }
  preset_filter {
    column = "branch"
    alias  = "Branch"
  }
  preset_filter {
    column = "runner.os"
    alias  = "Runner OS"
  }
  description = "Overview of observed CI workflow objectives, outcomes and duration. Use CI job diagnostics to investigate jobs and runners."

  panel {
    type = "text"
    position {
      x_coordinate = 0
      y_coordinate = 4
      width        = 12
      height       = 1
    }
    text_panel {
      content = "Panels are 7 days unless labelled; SLOs are 28 days. One emitted completed CI attempt is one observation. Cancelled attempts are diagnostic only; CI that never starts is excluded. No Events is not evidence of health. [CI job diagnostics](https://ui.honeycomb.io/${local.honeycomb_team}/environments/${local.honeycomb_environment}/board/${honeycombio_flexible_board.ci_diagnostics.id})"
    }
  }

  dynamic "panel" {
    for_each = honeycombio_slo.ci_observed
    content {
      type = "slo"
      position {
        x_coordinate = local.ci_overview_slo_x[panel.key]
        y_coordinate = 0
        width        = 4
        height       = 4
      }
      slo_panel {
        slo_id = panel.value.id
      }
    }
  }

  dynamic "panel" {
    for_each = local.ci_overview_positions
    content {
      type = "query"
      position {
        x_coordinate = panel.value.x
        y_coordinate = panel.value.y
        width        = panel.value.w
        height       = panel.value.h
      }
      query_panel {
        query_id            = honeycombio_query.ci_reliability[panel.key].id
        query_annotation_id = honeycombio_query_annotation.ci_reliability[panel.key].id
        query_style         = local.ci_reliability_queries[panel.key].query_style

        visualization_settings {
          chart {
            chart_index         = 0
            chart_type          = local.ci_reliability_queries[panel.key].chart_type
            use_log_scale       = panel.key == "volume"
            omit_missing_values = true
          }
        }
      }
    }
  }

}
