# State lives in S3 with native locking (use_lockfile, OpenTofu >= 1.10).
# No DynamoDB table is involved.
#
# Only what is identical everywhere lives here. The bucket name, the backend's
# own credentials and any endpoint override are supplied at init time through a
# gitignored backend config file, so no live identifier reaches git:
#
#   tofu init -backend-config=../../.local/credentials/backend.hcl
#
# The keys that file supplies — bucket, credentials, endpoints and the skip_*
# switches — take precedence over anything set below, so pointing the state at a
# local S3 implementation needs no edit here. See backend.hcl.example.
terraform {
  backend "s3" {
    key          = "home-cloud/vpn-cascade/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
