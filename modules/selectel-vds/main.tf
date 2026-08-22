# A Selectel cloud server used as a jump / relay host.
#
# Scope note: creating the Selectel *project* and its service user is NOT done
# here. That is a chicken-and-egg problem — those credentials are what this
# module authenticates with — so the project is created once by hand and its
# IDs are fed in as variables.

resource "openstack_compute_keypair_v2" "this" {
  name       = "${var.name}-key"
  public_key = var.ssh_public_key
}

resource "openstack_networking_secgroup_v2" "this" {
  name        = "${var.name}-sg"
  description = "Ingress filter for ${var.name}, managed by home-cloud-tofu"
}

resource "openstack_networking_secgroup_rule_v2" "ingress" {
  for_each = {
    for r in var.ingress_rules :
    "${r.protocol}-${r.port_min}-${r.port_max}-${replace(r.cidr, "/[./]/", "_")}" => r
  }

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = each.value.protocol
  port_range_min    = each.value.port_min
  port_range_max    = each.value.port_max
  remote_ip_prefix  = each.value.cidr
  description       = each.value.description
  security_group_id = openstack_networking_secgroup_v2.this.id
}

# Boot from a dedicated volume rather than an ephemeral disk, so the server can
# be resized or rebuilt without losing the root filesystem.
resource "openstack_blockstorage_volume_v3" "root" {
  name              = "${var.name}-root"
  size              = var.volume_size_gb
  volume_type       = var.volume_type
  availability_zone = var.availability_zone
  image_id          = data.openstack_images_image_v2.base.id

  lifecycle {
    # A change of base image would destroy a live relay. Rebuilds are done
    # explicitly, never as a side effect of an image catalogue update.
    ignore_changes = [image_id]
  }
}

data "openstack_images_image_v2" "base" {
  name        = var.image_name
  most_recent = true
}

resource "openstack_compute_instance_v2" "this" {
  name              = var.name
  flavor_name       = var.flavor_name
  key_pair          = openstack_compute_keypair_v2.this.name
  availability_zone = var.availability_zone
  security_groups   = [openstack_networking_secgroup_v2.this.name]
  metadata          = var.tags

  block_device {
    uuid                  = openstack_blockstorage_volume_v3.root.id
    source_type           = "volume"
    destination_type      = "volume"
    boot_index            = 0
    delete_on_termination = false
  }

  network {
    uuid = var.network_id
  }

  lifecycle {
    ignore_changes = [image_id]
  }
}

resource "openstack_networking_floatingip_v2" "this" {
  pool = data.openstack_networking_network_v2.external.name
}

data "openstack_networking_network_v2" "external" {
  network_id = var.external_network_id
}

# openstack_compute_floatingip_associate_v2 was removed in provider v3 —
# association is now a networking-level operation against the instance's port.
data "openstack_networking_port_v2" "instance" {
  device_id  = openstack_compute_instance_v2.this.id
  network_id = var.network_id
}

resource "openstack_networking_floatingip_associate_v2" "this" {
  floating_ip = openstack_networking_floatingip_v2.this.address
  port_id     = data.openstack_networking_port_v2.instance.id
}
