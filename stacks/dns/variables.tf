variable "aws_region" {
  description = "Region for the AWS provider. Route 53 is global, but the provider still needs one."
  type        = string
  default     = "us-east-2"
}

variable "zones" {
  description = <<-EOT
    Hosted zones to manage, keyed by a short handle used elsewhere in the repo.
    Zones that already exist in the account are imported rather than recreated —
    recreating a zone changes its name servers and breaks delegation.
  EOT
  type = map(object({
    name    = string
    comment = optional(string, "Managed by home-cloud-tofu")
  }))
  default = {}
}
