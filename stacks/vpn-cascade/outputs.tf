output "origin_ip" {
  description = "GCP origin address."
  value       = module.origin.external_ip
  sensitive   = true
}

output "relay_ip" {
  description = "Selectel relay address."
  value       = module.relay.floating_ip
  sensitive   = true
}

output "vpn_fqdn" {
  description = "Public name clients use."
  value       = module.vpn_record.fqdn
  sensitive   = true
}

output "active_hop" {
  description = "Which hop the public name currently resolves to."
  value       = var.dns_target
}
