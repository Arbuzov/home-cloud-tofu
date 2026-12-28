variable "aws_region" {
  description = "Region for the AWS provider. Route 53 is global, but the provider still needs one."
  type        = string
  default     = "us-east-1"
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

variable "zones" {
  description = <<-EOT
    Optional replacement for the public zone map. Keys are state addresses.
    Zones that already exist in the account are imported rather than recreated —
    recreating a zone changes its name servers and breaks delegation.
  EOT
  type = map(object({
    name    = string
    comment = optional(string, "Managed by home-cloud-tofu")
  }))
  default = null
}
