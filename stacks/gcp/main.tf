terraform {
  required_version = ">= 1.10.0"
}

# Public compute settings used by the cascade. Resource IDs, IPs and
# administrative access parameters belong to the private inputs.
output "origin" {
  value = {
    region            = "us-central1"
    zone              = "us-central1-a"
    machine_type      = "e2-micro"
    network_tier      = "PREMIUM"
    network           = "default"
    tags              = ["vpn"]
    boot_disk_size_gb = 30
    boot_disk_type    = "pd-standard"
    image             = "debian-cloud/debian-12-bookworm-v20260609"
  }
}

# These observations describe the running service. They do not create
# buckets, change deletion policies or grant firewall access.
output "observed" {
  value = {
    compute = {
      vcpus                 = 2
      memory_gb             = 1
      provisioning_model    = "STANDARD"
      reserved_external_ip  = true
      ephemeral_internal_ip = true
      ip_forwarding         = false
      deletion_protection   = false
      boot_disk_auto_delete = true
      instance_groups       = 0
      snapshots             = 0
      custom_images         = 0
      reservations          = 0
    }
    ingress = {
      default_rules = ["icmp", "internal", "ssh", "rdp"]
      proxy         = "TCP to tagged instances"
    }
    storage = {
      location                     = "US"
      storage_class                = "STANDARD"
      access_control               = "Fine-grained"
      soft_delete                  = true
      encryption                   = "Google-managed"
      buckets                      = 2
      buckets_with_lifecycle_rules = 1
    }
  }
}
