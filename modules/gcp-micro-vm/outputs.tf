output "external_ip" {
  description = "Reserved external address. Sensitive: it is the live endpoint and must not land in logs or in git."
  value       = google_compute_address.this.address
  sensitive   = true
}

output "internal_ip" {
  description = "Internal address of the instance."
  value       = google_compute_instance.this.network_interface[0].network_ip
  sensitive   = true
}

output "instance_name" {
  description = "Name of the created instance."
  value       = google_compute_instance.this.name
}

output "self_link" {
  description = "Self link of the instance."
  value       = google_compute_instance.this.self_link
}
