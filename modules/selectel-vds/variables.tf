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

variable "ssh_public_key" {
  description = "Contents of the SSH public key, in authorized_keys format."
  type        = string
}

variable "ingress_rules" {
  description = <<-EOT
    Security-group rules. Deliberately explicit and narrow: this box is a relay
    with a public address, and an open forwarder is an open proxy. SSH should
    be restricted to known source ranges, which is why they are a variable.
  EOT
  type = list(object({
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
