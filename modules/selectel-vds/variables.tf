variable "name" {
  description = "Server name."
  type        = string
}

variable "flavor_name" {
  description = "Flavor. The relay only forwards packets, so the smallest shape is enough."
  type        = string
  default     = "SL1.1-1024"
}

variable "image_name" {
  description = "Base image name as published in the Selectel image catalogue."
  type        = string
  default     = "Debian 12 64-bit"
}

variable "availability_zone" {
  description = "Availability zone, e.g. ru-7a."
  type        = string
}

variable "volume_size_gb" {
  description = "Root volume size in GB."
  type        = number
  default     = 10
}

variable "volume_type" {
  description = "Volume type, e.g. universal.<az> or fast.<az>."
  type        = string
}

variable "network_id" {
  description = "ID of the private network to attach. Supplied from a gitignored tfvars file."
  type        = string
}

variable "external_network_id" {
  description = "ID of the external network the floating IP is allocated from."
  type        = string
}

variable "external_network_name" {
  description = "Optional additional name filter for the floating IP network."
  type        = string
  default     = null
}

variable "ssh_public_key" {
  description = "Contents of the SSH public key, in authorized_keys format."
  type        = string
}

variable "ingress_rules" {
  description = <<-EOT
    Security-group rules keyed by non-sensitive handles. Keep source CIDRs
    in the values so they never become part of a resource address.
  EOT
  type = map(object({
    protocol    = string
    port_min    = number
    port_max    = number
    cidr        = string
    description = optional(string, "")
  }))
}

variable "tags" {
  description = "Metadata applied to the instance."
  type        = map(string)
  default     = {}
}
