# A single Route 53 record set.
#
# TTL defaults to 60s on purpose: the VPN A record gets cut over between hosts
# whenever a prefix is throttled, and a long TTL turns a two-minute failover
# into an hour of dead tunnel.
resource "aws_route53_record" "this" {
  zone_id         = var.zone_id
  name            = var.name
  type            = var.type
  ttl             = var.ttl
  records         = var.records
  allow_overwrite = var.allow_overwrite
}
