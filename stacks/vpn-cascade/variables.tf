# ---------------------------------------------------------------------------
# AWS / DNS
# ---------------------------------------------------------------------------

variable "aws_region" {
  type    = string
  default = "us-east-2"
}

variable "aws_access_key_id" {
  description = "Static AWS access key. Leave unset to fall back to AWS_PROFILE / AWS_ACCESS_KEY_ID from the environment."
  type        = string
  default     = null
  sensitive   = true
}

variable "aws_secret_access_key" {
  description = "Static AWS secret key, paired with aws_access_key_id."
  type        = string
  default     = null
  sensitive   = true
}

variable "aws_endpoint_url" {
  description = "Override endpoint for STS/Route53 (e.g. a local LocalStack instance). Leave unset to hit real AWS."
  type        = string
  default     = null
  sensitive   = true
}

variable "dns_zone_name" {
  description = "Name of the hosted zone that holds the VPN records, e.g. example.com."
  type        = string
  sensitive   = true
}

variable "vpn_hostname" {
  description = "FQDN clients connect to. Pointing this at the relay rather than the origin is what makes a cutover a DNS change."
  type        = string
  sensitive   = true
}

variable "dns_ttl" {
  description = "TTL for the VPN record. Keep it at 60 so a cutover takes a minute, not an hour."
  type        = number
  default     = 60
}

variable "dns_target" {
  description = <<-EOT
    Which hop the public name resolves to, "relay" or "origin".
    Adjust origin_allowed_cidrs together with this setting (docs/cutover.md).
  EOT
  type        = string
  default     = "relay"

  validation {
    condition     = contains(["relay", "origin"], var.dns_target)
    error_message = "dns_target must be relay or origin."
  }
}

# ---------------------------------------------------------------------------
# GCP — origin
# ---------------------------------------------------------------------------

variable "gcp_project_id" {
  type      = string
  sensitive = true
}

variable "gcp_region" {
  type    = string
  default = null
}

variable "gcp_zone" {
  type    = string
  default = null
}

variable "gcp_network_tier" {
  description = "Override the GCP profile only for a planned address replacement."
  type        = string
  default     = null
}

variable "origin_name" {
  description = "Existing instance name from the private inventory."
  type        = string
  sensitive   = true
}

variable "origin_address_name" {
  description = "Name of the existing reserved IP resource when it differs from the VM-based default."
  type        = string
  default     = null
  sensitive   = true
}

variable "origin_ports" {
  description = "TCP ports the origin listens on. The real ports live in the gitignored tfvars file."
  type        = list(string)
  sensitive   = true

  validation {
    condition = (
      length(var.origin_ports) > 0 &&
      length(var.origin_ports) == length(distinct(var.origin_ports)) &&
      alltrue([for p in var.origin_ports : try(can(regex("^[1-9][0-9]{0,4}$", p)) && tonumber(p) <= 65535, false)])
    )
    error_message = "Use unique TCP ports between 1 and 65535."
  }
}

variable "origin_allowed_cidrs" {
  description = <<-EOT
    Who may reach the origin's proxy port. Once the relay is live this should
    be the relay address only — leaving it open to the world exposes the origin
    directly to probing.
  EOT
  type        = list(string)
  sensitive   = true
}

variable "origin_ssh_cidrs" {
  description = "Source ranges allowed to SSH into the origin."
  type        = list(string)
  sensitive   = true
}

# ---------------------------------------------------------------------------
# Selectel — relay
# ---------------------------------------------------------------------------

variable "selectel_region" {
  type    = string
  default = null
}

variable "selectel_az" {
  type    = string
  default = null
}

variable "selectel_network_id" {
  type      = string
  sensitive = true
}

variable "selectel_external_network_id" {
  type      = string
  sensitive = true
}

variable "selectel_external_network_name" {
  description = "If set, require the external network to match both its ID and this pool name."
  type        = string
  default     = null
  sensitive   = true
}

variable "selectel_volume_type" {
  type    = string
  default = null
}

variable "relay_name" {
  type      = string
  default   = "vpn-relay"
  sensitive = true
}

variable "relay_client_cidr" {
  description = "IPv4 range allowed to connect to the relay's proxy ports."
  type        = string
  sensitive   = true
  nullable    = false

  validation {
    condition     = can(cidrnetmask(var.relay_client_cidr))
    error_message = "Use an IPv4 network in CIDR notation for the relay."
  }
}

variable "relay_ssh_cidrs" {
  description = "Source ranges allowed to SSH into the relay."
  type        = list(string)
  sensitive   = true
}

# ---------------------------------------------------------------------------
# Shared
# ---------------------------------------------------------------------------

variable "ssh_public_key" {
  description = "Public key installed on both hops."
  type        = string
  sensitive   = true
}

variable "ssh_user" {
  description = "Login on the GCP origin."
  type        = string
  sensitive   = true
}
