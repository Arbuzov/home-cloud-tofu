mock_provider "aws" {}

variables {
  localstack_ip = "127.0.0.1"
}

run "example_records" {
  command = plan

  variables {
    records = {
      vpn = { target = "relay" }
      web = { target = "origin", ttl = 300 }
    }
  }

  assert {
    condition = (
      output.records["vpn.tofu-lab.test"].address == "203.0.113.20" &&
      output.records["vpn.tofu-lab.test"].ttl == 60 &&
      output.records["web.tofu-lab.test"].address == "192.0.2.10" &&
      output.records["web.tofu-lab.test"].ttl == 300
    )
    error_message = "The two hosts must use documentation addresses and independent TTLs."
  }
}

run "reject_nonlocal_gateway" {
  command = plan

  variables {
    localstack_ip = "192.0.2.1"
  }

  expect_failures = [var.localstack_ip]
}

run "reject_custom_domain" {
  command = plan

  variables {
    zone_label = "example.com"
  }

  expect_failures = [var.zone_label]
}

run "reject_invalid_ttl" {
  command = plan

  variables {
    records = { vpn = { target = "relay", ttl = 0 } }
  }

  expect_failures = [var.records]
}
