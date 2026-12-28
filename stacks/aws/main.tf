# Hosted zones only. Records belong to the stack that owns the thing they point
# at — the VPN A record lives in stacks/vpn-cascade, not here — so that
# destroying a project cleans up its own DNS and nothing else.
module "zone" {
  source   = "../../modules/aws-dns-zone"
  for_each = var.zones == null ? local.public_zones : var.zones

  name    = each.value.name
  comment = each.value.comment
}
