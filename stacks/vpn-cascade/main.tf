# The VPN cascade: clients reach a relay, the relay forwards to an origin.
#
#   client -> relay (Selectel, RU)  -> origin (GCP, US) -> internet
#
# Only the rented resources and the packet filters are described here. What
# runs on the boxes is the Ansible repository's job, and the proxy's own config
# is deliberately out of scope — it holds key material.

# The zone is looked up rather than imported through remote state: a data
# source keeps the two stacks independent, so stacks/dns can be applied,
# refactored or moved without this stack noticing.
data "aws_route53_zone" "main" {
  name         = "${var.dns_zone_name}."
  private_zone = false
}

# --- origin ----------------------------------------------------------------

module "origin" {
  source = "../../modules/gcp-micro-vm"

  name         = var.origin_name
  zone         = var.gcp_zone
  region       = var.gcp_region
  network_tier = var.gcp_network_tier
  tags         = ["vpn"]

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
  availability_zone = var.selectel_az
  volume_type       = var.selectel_volume_type

  network_id          = var.selectel_network_id
  external_network_id = var.selectel_external_network_id

  ssh_public_key = var.ssh_public_key

  ingress_rules = concat(
    [
      for cidr in var.relay_ssh_cidrs : {
        protocol    = "tcp"
        port_min    = 22
        port_max    = 22
        cidr        = cidr
        description = "Administrative access"
      }
    ],
    [
      for port in var.origin_ports : {
        protocol    = "tcp"
        port_min    = tonumber(port)
        port_max    = tonumber(port)
        cidr        = "0.0.0.0/0"
        description = "Client-facing forwarder"
      }
    ],
  )

  tags = {
    role = "vpn-relay"
  }
}

# --- dns -------------------------------------------------------------------

# One record, pointed at whichever hop dns_target selects. Failing back to the
# origin is a variable flip plus an apply.
module "vpn_record" {
  source = "../../modules/aws-dns-record"

  zone_id = data.aws_route53_zone.main.zone_id
  name    = var.vpn_hostname
  type    = "A"
  ttl     = var.dns_ttl

  records = [
    var.dns_target == "relay" ? module.relay.floating_ip : module.origin.external_ip
  ]

  # The record predates this repository, so the first apply adopts it.
  allow_overwrite = true
}
