output "zone_id" {
  description = "Hosted zone ID, consumed by the aws-dns-record module."
  value       = aws_route53_zone.this.zone_id
}

output "name" {
  description = "Domain name of the zone."
  value       = aws_route53_zone.this.name
}

output "name_servers" {
  description = "Name servers to configure at the registrar (one-time manual step)."
  value       = aws_route53_zone.this.name_servers
}
