output "floating_ip" {
  description = "Public address of the relay. Sensitive: publishing it defeats the point of the relay."
  value       = openstack_networking_floatingip_v2.this.address
  sensitive   = true
}

output "instance_id" {
  description = "ID of the created server."
  value       = openstack_compute_instance_v2.this.id
}

output "security_group_id" {
  description = "ID of the security group, for attaching extra rules from a stack."
  value       = openstack_networking_secgroup_v2.this.id
}
