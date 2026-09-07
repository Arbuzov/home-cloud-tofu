# All three providers are configured here, at the stack level. Modules never
# configure a provider themselves — that is what keeps a multi-cloud monorepo
# from collapsing into one tangled graph.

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
      Stack     = "vpn-cascade"
    }
  }
}

provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
  zone    = var.gcp_zone
}

# Authentication comes from OS_* environment variables (clouds.yaml is
# gitignored). Selectel issues these for a service user scoped to one project.
provider "openstack" {
  region = var.selectel_region
}
