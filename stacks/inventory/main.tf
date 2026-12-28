terraform {
  required_version = ">= 1.10.0"
}

# This root only reads a local snapshot. It owns no infrastructure.
variable "observations" {
  description = "Private observations, grouped by evidence source. No credentials or raw provider responses."
  type = list(object({
    cloud       = string
    kind        = string
    source      = string
    observed_at = string
    attributes  = map(string)
  }))
  sensitive = true
  nullable  = false

  validation {
    condition = alltrue([
      for item in var.observations :
      contains(["aws", "gcp", "selectel"], item.cloud) &&
      contains(["api", "dns", "monitoring", "configuration", "console"], item.source) &&
      can(timeadd(item.observed_at, "0s")) && length(item.attributes) > 0
    ])
    error_message = "Every observation needs a supported cloud, source, timestamp and attributes."
  }
}

locals {
  clouds = ["aws", "gcp", "selectel"]
  # Only fixed categories and counts may leave the private snapshot.
  counts = {
    for cloud in local.clouds : cloud => {
      for source in ["api", "dns", "monitoring", "configuration", "console"] :
      source => nonsensitive(length([
        for item in var.observations : 1 if item.cloud == cloud && item.source == source
      ]))
    }
  }
}

output "observation_counts" {
  description = "Evidence counts. Zero means no evidence from that source."
  value       = local.counts
}
