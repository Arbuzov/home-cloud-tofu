output "zone_ids" {
  description = "Hosted zone IDs keyed by handle."
  value       = { for k, m in module.zone : k => m.zone_id }
  sensitive   = true
}

output "name_servers" {
  description = "Name servers per zone. Compare against the registrar after creating a zone."
  value       = { for k, m in module.zone : k => m.name_servers }
  sensitive   = true
}
