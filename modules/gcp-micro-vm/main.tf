# A single always-free-shaped GCP VM with a reserved external address.
#
# Deliberately does NOT install anything: OS-level configuration belongs to the
# Ansible repository. This module owns the rented hardware and the packet
# filter, nothing above that line.

# A reserved regional address, so the IP survives a stop/start and a DNS record
# can safely point at it. Note that an in-use external IPv4 is billed even on
# the free tier — this is the one line item that is not covered by Always Free.
resource "google_compute_address" "this" {
  name         = "${var.name}-ip"
  region       = var.region
  address_type = "EXTERNAL"
  network_tier = var.network_tier
}

resource "google_compute_instance" "this" {
  name         = var.name
  machine_type = var.machine_type
  zone         = var.zone
  tags         = var.tags
  labels       = var.labels

  boot_disk {
    # Same policy as the Selectel module: deleting the instance must not take
    # the data with it. Rebuilds are explicit; orphaned disks are cleaned by
    # hand.
    auto_delete = false

    initialize_params {
      image = var.image
      size  = var.boot_disk_size_gb
      type  = var.boot_disk_type
    }
  }

  network_interface {
    network = var.network

    # A public address is the point of this module: the VM is an
    # internet-facing endpoint, not a private workload behind a NAT.
    #trivy:ignore:AVD-GCP-0031
    access_config {
      nat_ip       = google_compute_address.this.address
      network_tier = var.network_tier
    }
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${var.ssh_public_key}"
    # Only the key supplied above may log in; project-wide keys are refused.
    block-project-ssh-keys = "TRUE"
  }

  metadata_startup_script = var.startup_script

  # The lab treats instances as cattle only up to the disk: a rebuild loses
  # local state, so guard against an accidental replacement.
  lifecycle {
    ignore_changes = [metadata_startup_script]
  }
}

resource "google_compute_firewall" "ingress" {
  for_each = var.ingress_rules

  name        = "${var.name}-${each.key}"
  network     = var.network
  description = each.value.description
  direction   = "INGRESS"

  allow {
    protocol = each.value.protocol
    ports    = each.value.ports
  }

  source_ranges = each.value.source_ranges
  target_tags   = var.tags

  lifecycle {
    # With no tags the rule would apply to every instance in the VPC.
    precondition {
      condition     = length(var.tags) > 0
      error_message = "ingress_rules require at least one network tag, otherwise the rule targets the whole VPC."
    }
  }
}
