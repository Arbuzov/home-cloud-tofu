# The VPN cascade: clients reach a relay, the relay forwards to an origin.
#
#   client -> relay (Selectel, RU)  -> origin (GCP, US) -> internet
#
# Only the rented resources and the packet filters are described here. What
# runs on the boxes is the Ansible repository's job, and the proxy's own config
# is deliberately out of scope — it holds key material.

# The zone is looked up rather than imported through remote state: a data
# source keeps the two stacks independent, so stacks/aws can be applied,
# refactored or moved without this stack noticing.
data "aws_route53_zone" "main" {
  name         = "${var.dns_zone_name}."
  private_zone = false
}

# --- origin ----------------------------------------------------------------

module "gcp" {
  source = "../../stacks/gcp"
}

module "selectel" {
  source = "../../stacks/selectel"
}

locals {
  origin = module.gcp.origin
  relay  = module.selectel.relay

  gcp_region      = coalesce(var.gcp_region, local.origin.region)
  gcp_zone        = coalesce(var.gcp_zone, local.origin.zone)
  selectel_region = coalesce(var.selectel_region, local.relay.region)
}

module "origin" {
  source = "../../modules/gcp-micro-vm"

  name              = var.origin_name
  address_name      = var.origin_address_name
  zone              = local.gcp_zone
  region            = local.gcp_region
  network_tier      = coalesce(var.gcp_network_tier, local.origin.network_tier)
  machine_type      = local.origin.machine_type
  boot_disk_size_gb = local.origin.boot_disk_size_gb
  boot_disk_type    = local.origin.boot_disk_type
  image             = local.origin.image
  network           = local.origin.network
  tags              = local.origin.tags

  ssh_user       = var.ssh_user
  ssh_public_key = var.ssh_public_key

  ingress_rules = {
    proxy = {
      protocol      = "tcp"
      ports         = var.origin_ports
      source_ranges = var.origin_allowed_cidrs
      description   = "Proxy inbound, restricted to the relay"
    }
    ssh = {
      protocol      = "tcp"
      ports         = ["22"]
      source_ranges = var.origin_ssh_cidrs
      description   = "Administrative access"
    }
  }

  labels = {
    role = "vpn-origin"
  }
}

# --- relay -----------------------------------------------------------------

module "relay" {
  source = "../../modules/selectel-vds"

  name              = var.relay_name
  availability_zone = coalesce(var.selectel_az, local.relay.availability_zone)
  volume_type       = coalesce(var.selectel_volume_type, local.relay.volume_type)
  volume_size_gb    = local.relay.volume_size_gb
  image_name        = local.relay.image_name
  flavor_name       = local.relay.flavor_name

  network_id            = var.selectel_network_id
  external_network_id   = var.selectel_external_network_id
  external_network_name = var.selectel_external_network_name

  ssh_public_key = var.ssh_public_key

  ingress_rules = merge(
    {
      for i in range(nonsensitive(length(var.relay_ssh_cidrs))) : "ssh-${i}" => {
        protocol    = "tcp"
        port_min    = 22
        port_max    = 22
        cidr        = var.relay_ssh_cidrs[i]
        description = "Administrative access"
      }
    },
    {
      for i in range(nonsensitive(length(var.origin_ports))) : "proxy-${i}" => {
        protocol    = "tcp"
        port_min    = tonumber(var.origin_ports[i])
        port_max    = tonumber(var.origin_ports[i])
        cidr        = var.relay_client_cidr
        description = "Client-facing forwarder"
      }
    },
  )

  tags = {
    role = "vpn-relay"
  }
}

# --- dns -------------------------------------------------------------------

locals {
  active_ip = var.dns_target == "relay" ? module.relay.floating_ip : module.origin.external_ip
}

# A direct cutover also requires adjusting the origin firewall (docs/cutover.md).
module "vpn_record" {
  source = "../../modules/aws-dns-record"

  zone_id = data.aws_route53_zone.main.zone_id
  name    = var.vpn_hostname
  type    = "A"
  ttl     = var.dns_ttl

  records = [local.active_ip]

  # The record predates this repository, so the first apply adopts it.
  allow_overwrite = true
}
