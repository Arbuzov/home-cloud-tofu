variable "name" {
  description = "Instance name; also used as the prefix for the address and firewall rules."
  type        = string
}

variable "address_name" {
  description = "Optional name of a reserved address. Defaults to the instance name with an -ip suffix."
  type        = string
  default     = null
}

variable "zone" {
  description = "GCP zone of the instance."
  type        = string
  default     = "us-central1-a"
}

variable "region" {
  description = "GCP region, must match the zone."
  type        = string
  default     = "us-central1"
}

variable "machine_type" {
  description = "Compute Engine machine type."
  type        = string
  default     = "e2-micro"
}

variable "image" {
  description = "Boot image."
  type        = string
  default     = "debian-cloud/debian-12"
}

variable "boot_disk_size_gb" {
  description = "Boot disk size in GB."
  type        = number
  default     = 30
}

variable "boot_disk_type" {
  description = "Boot disk type."
  type        = string
  default     = "pd-standard"
}

variable "network_tier" {
  description = "Network tier for the reserved IP and VM. Review address replacement and DNS before changing tiers."
  type        = string
  default     = "STANDARD"

  validation {
    condition     = contains(["STANDARD", "PREMIUM"], var.network_tier)
    error_message = "network_tier must be STANDARD or PREMIUM."
  }
}

variable "network" {
  description = "VPC network name."
  type        = string
  default     = "default"
}

variable "tags" {
  description = "Network tags attached to the instance; firewall rules target these."
  type        = list(string)
  default     = []
}

variable "ingress_rules" {
  description = <<-EOT
    Firewall rules to create. Each entry opens the given TCP/UDP ports to the
    given source ranges. Source ranges live in a gitignored tfvars file
    whenever they are narrower than the whole internet.
  EOT
  type = map(object({
    protocol      = string
    ports         = list(string)
    source_ranges = list(string)
    description   = optional(string, "")
  }))
  default = {}
}

variable "ssh_public_key" {
  description = "Contents of the SSH public key, in authorized_keys format."
  type        = string
}

variable "ssh_user" {
  description = "Login the SSH key is bound to."
  type        = string
}

variable "startup_script" {
  description = "Optional startup script. Provisioning proper is done by home-k8s-ansible, so keep this minimal."
  type        = string
  default     = null
}

variable "labels" {
  description = "Labels applied to the instance."
  type        = map(string)
  default     = {}
}
