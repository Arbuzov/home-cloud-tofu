terraform {
  backend "s3" {
    key          = "home-cloud/vpn-cascade/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
