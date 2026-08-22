# Credentials come from the environment (AWS_PROFILE or access keys), never
# from a variable file.
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      ManagedBy = "home-cloud-tofu"
      Stack     = "dns"
    }
  }
}
