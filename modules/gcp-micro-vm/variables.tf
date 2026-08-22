variable "name" {
  description = "Instance name; also used as the prefix for the address and firewall rules."
  type        = string
}

variable "zone" {
  description = "GCP zone. Keep the instance in us-west1, us-central1 or us-east1 to stay inside the Always Free tier."
  type        = string
  default     = "us-central1-a"
}

variable "region" {
  description = "GCP region, must match the zone."
  type        = string
  default     = "us-central1"
}

variable "machine_type" {
  description = "e2-micro is the Always Free shape. Anything larger is billed."
  type        = string
  default     = "e2-micro"
}

variable "image" {
  description = "Boot image."
  type        = string
  default     = "debian-cloud/debian-12"
}

variable "boot_disk_size_gb" {
  description = "Boot disk size. 30 GB of pd-standard is the Always Free allowance."
  type        = number
  default     = 30
}

variable "boot_disk_type" {
  description = "Disk type. pd-standard is the free one; pd-balanced is billed."
  type        = string
  default     = "pd-standard"
}

variable "network_tier" {
  description = <<-EOT
    STANDARD or PREMIUM. STANDARD is the important one for this lab: it comes
    with a far larger free egress allowance, which is what a VPN box actually
    consumes. It cannot be changed in place — switching tiers replaces the
    static address, which means a DNS cutover.
  EOT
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
