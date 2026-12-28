run "separate_monitoring_from_cloud_inventory" {
  command = plan

  variables {
    observations = [
      {
        cloud       = "gcp"
        kind        = "instance"
        source      = "monitoring"
        observed_at = "2026-01-01T00:00:00Z"
        attributes  = { name = "example" }
      }
    ]
  }

  assert {
    condition = (
      output.observation_counts.gcp.monitoring == 1 &&
      output.observation_counts.gcp.api == 0 &&
      output.observation_counts.aws.monitoring == 0
    )
    error_message = "A monitoring signal cannot be counted as a control plane response."
  }
}

run "reject_unknown_source" {
  command = plan

  variables {
    observations = [
      {
        cloud       = "aws"
        kind        = "zone"
        source      = "guess"
        observed_at = "2026-01-01T00:00:00Z"
        attributes  = { name = "example.test" }
      }
    ]
  }

  expect_failures = [var.observations]
}
