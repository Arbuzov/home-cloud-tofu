mock_provider "aws" {
  mock_data "aws_route53_zone" {
    defaults = { zone_id = "ZTEST" }
  }
}

mock_provider "google" {
  mock_resource "google_compute_address" {
    defaults = { address = "192.0.2.10" }
  }
}

mock_provider "openstack" {
  mock_resource "openstack_networking_floatingip_v2" {
    defaults = { address = "203.0.113.20" }
  }
}

variables {
  dns_zone_name                  = "tofu-lab.test"
  vpn_hostname                   = "vpn.tofu-lab.test"
  gcp_project_id                 = "example-project"
  origin_name                    = "example-origin"
  origin_address_name            = "example-reserved-address"
  origin_ports                   = ["10443"]
  origin_allowed_cidrs           = ["203.0.113.20/32"]
  origin_ssh_cidrs               = ["198.51.100.1/32"]
  relay_client_cidr              = "192.0.2.0/24"
  relay_ssh_cidrs                = ["198.51.100.1/32"]
  selectel_network_id            = "00000000-0000-0000-0000-000000000001"
  selectel_external_network_id   = "00000000-0000-0000-0000-000000000002"
  selectel_external_network_name = "test-external"
  ssh_user                       = "example"
  ssh_public_key                 = "test-only"
}

run "relay_by_default" {
  command = apply

  assert {
    condition     = output.active_hop == "relay" && local.active_ip == "203.0.113.20"
    error_message = "The default A record must target the Selectel relay."
  }
}

run "direct_origin" {
  command = apply

  variables {
    dns_target           = "origin"
    origin_allowed_cidrs = ["203.0.113.20/32", "192.0.2.0/24"]
  }

  assert {
    condition     = output.active_hop == "origin" && local.active_ip == "192.0.2.10"
    error_message = "The fallback A record must target the GCP origin."
  }

  assert {
    condition = (
      contains(var.origin_allowed_cidrs, "${module.relay.floating_ip}/32") &&
      contains(var.origin_allowed_cidrs, var.relay_client_cidr)
    )
    error_message = "Allow both routes while clients may still have the relay address cached."
  }
}

run "unknown_target" {
  command = plan

  variables {
    dns_target = "unknown"
  }

  expect_failures = [var.dns_target]
}

run "duplicate_ports" {
  command = plan

  variables {
    origin_ports = ["10443", "10443"]
  }

  expect_failures = [var.origin_ports]
}

run "reject_malformed_client_range" {
  command = plan

  variables {
    relay_client_cidr = "example.test"
  }

  expect_failures = [var.relay_client_cidr]
}
