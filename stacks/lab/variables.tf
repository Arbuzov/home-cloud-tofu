variable "localstack_ip" {
  description = "Loopback or private IPv4 address of the LocalStack gateway."
  type        = string
  nullable    = false
  sensitive   = true

  validation {
    condition = (
      can(cidrnetmask("${var.localstack_ip}/32")) &&
      can(regex("^(127[.]|10[.]|192[.]168[.]|172[.](1[6-9]|2[0-9]|3[01])[.])", var.localstack_ip))
    )
    error_message = "LocalStack requires a loopback or private IPv4 address."
  }
}

variable "zone_label" {
  description = "Single label under .test for this sandbox."
  type        = string
  default     = "tofu-lab"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z]([a-z0-9-]{0,61}[a-z0-9])?$", var.zone_label))
    error_message = "Use one lowercase DNS label without a suffix."
  }
}

variable "records" {
  description = "A records pointing to documentation addresses."
  type = map(object({
    target = string
    ttl    = optional(number, 60)
  }))
  default  = { vpn = { target = "relay" } }
  nullable = false

  validation {
    condition = alltrue([
      for name, record in var.records : try(
        can(regex("^[a-z]([a-z0-9-]{0,61}[a-z0-9])?$", name)) &&
        contains(["relay", "origin"], record.target) &&
        record.ttl >= 1 && record.ttl <= 86400 && floor(record.ttl) == record.ttl,
        false
      )
    ])
    error_message = "Use single lowercase labels, relay or origin, and a whole TTL from 1 to 86400 seconds."
  }
}
