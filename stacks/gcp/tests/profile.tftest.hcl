run "origin_profile" {
  command = plan

  assert {
    condition     = startswith(output.origin.zone, "${output.origin.region}-") && output.origin.network_tier == "PREMIUM"
    error_message = "The zone must match the region and the reserved address uses the Premium tier."
  }

  assert {
    condition     = output.observed.storage.buckets_with_lifecycle_rules <= output.observed.storage.buckets
    error_message = "Lifecycle rule coverage cannot exceed the bucket count."
  }
}
