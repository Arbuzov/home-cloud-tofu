variable "zone_id" {
  description = "Route 53 hosted zone ID the record belongs to."
  type        = string
}

variable "name" {
  description = "Fully qualified record name (vpn.example.com)."
  type        = string
}

variable "type" {
  description = "Record type."
  type        = string
  default     = "A"

  validation {
    condition     = contains(["A", "AAAA", "CNAME", "TXT", "MX", "SRV", "CAA", "NS"], var.type)
    error_message = "Unsupported record type for this module."
  }
}

variable "records" {
  description = "Record values. For A records these are the live IPs, so they are supplied from a gitignored tfvars file."
  type        = list(string)
  sensitive   = true
}

variable "ttl" {
  description = "TTL in seconds. Keep it low (60) on anything that may be cut over during a DPI incident."
  type        = number
  default     = 60
}

variable "allow_overwrite" {
  description = "Take over a record that already exists outside of state. Useful when importing hand-made records."
  type        = bool
  default     = false
}
