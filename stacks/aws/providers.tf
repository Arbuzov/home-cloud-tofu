# Credentials come from the environment (AWS_PROFILE or access keys) by
# default. aws_access_key_id/aws_secret_access_key let a shared var-file
# (e.g. -var-file=../../.local/credentials/creds.tfvars) override that — see creds.tfvars.example.
provider "aws" {
  region     = var.aws_region
  access_key = var.aws_access_key_id
  secret_key = var.aws_secret_access_key

  endpoints {
    sts     = var.aws_endpoint_url
    route53 = var.aws_endpoint_url
  }

  default_tags {
    tags = {
      ManagedBy = "home-cloud-tofu"
      Stack     = "dns"
    }
  }
}
