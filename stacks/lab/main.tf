terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "local" {
    path          = "../../.local/state/lab/terraform.tfstate"
    workspace_dir = "../../.local/state/lab/workspaces"
  }
}

locals {
  endpoint = "http://${var.localstack_ip}:4566"
  zone     = "${var.zone_label}.test"
  addresses = {
    origin = "192.0.2.10"
    relay  = "203.0.113.20"
  }
}

provider "aws" {
  region                      = "us-east-2"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  max_retries                 = 1

  endpoints {
    route53 = local.endpoint
    sts     = local.endpoint
  }
}

module "zone" {
  source = "../../modules/aws-dns-zone"

  name    = local.zone
  comment = "Disposable LocalStack zone"
}

module "record" {
  source   = "../../modules/aws-dns-record"
  for_each = var.records

  zone_id = module.zone.zone_id
  name    = "${each.key}.${local.zone}"
  type    = "A"
  ttl     = each.value.ttl
  records = [local.addresses[each.value.target]]
}

output "records" {
  value = {
    for name, record in var.records : "${name}.${local.zone}" => {
      address = local.addresses[record.target]
      ttl     = record.ttl
    }
  }
}
