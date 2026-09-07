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
}

variable "dns_zone_name" {
  description = "Name of the hosted zone that holds the VPN records, e.g. example.com."
  type        = string
}

variable "vpn_hostname" {
  description = "FQDN clients connect to. Pointing this at the relay rather than the origin is what makes a cutover a DNS change."
  type        = string
}

variable "dns_ttl" {
  description = "TTL for the VPN record. Keep it at 60 so a cutover takes a minute, not an hour."
  type        = number
  default     = 60
}

variable "dns_target" {
  description = <<-EOT
    Which hop the public name resolves to: "relay" or "origin". Flipping this
    variable is the whole failover procedure.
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
  type = string
}

variable "gcp_region" {
  type    = string
  default = "us-central1"
}

variable "gcp_zone" {
  type    = string
  default = "us-central1-a"
}

variable "gcp_network_tier" {
  description = "STANDARD keeps egress inside the free allowance. Changing it replaces the address."
  type        = string
  default     = "STANDARD"
}

variable "origin_name" {
  type    = string
  default = "vpn-gw"
}

variable "origin_ports" {
  description = "TCP ports the origin listens on. The real ports live in the gitignored tfvars file."
  type        = list(string)
  default     = ["443"]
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
  default = "ru-7"
}

variable "selectel_az" {
  type    = string
  default = "ru-7a"
}

variable "selectel_network_id" {
  type      = string
  sensitive = true
}

variable "selectel_external_network_id" {
  type      = string
  sensitive = true
}

variable "selectel_volume_type" {
  type    = string
  default = "universal.ru-7a"
}

variable "relay_name" {
  type    = string
  default = "vpn-relay"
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
}

variable "ssh_user" {
  description = "Login on the GCP origin."
  type        = string
}
