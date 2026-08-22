# State lives in S3 with native locking (use_lockfile, OpenTofu >= 1.10).
# No DynamoDB table is involved.
#
# The bucket name is deliberately left out of git: it is supplied at init time
# through a backend config file, which is gitignored.
#
#   tofu init -backend-config=../../backend.hcl
#
terraform {
  backend "s3" {
    key          = "home-cloud/dns/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
