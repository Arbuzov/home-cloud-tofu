variable "name" {
  description = "Domain name of the hosted zone, without a trailing dot (example.com)."
  type        = string
}

variable "comment" {
  description = "Free-form comment stored on the zone."
  type        = string
  default     = "Managed by home-cloud-tofu"
}

variable "force_destroy" {
  description = "Destroy the zone even if it still contains records. Keep false."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to the zone."
  type        = map(string)
  default     = {}
}
