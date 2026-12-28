mock_provider "aws" {}

run "published_zones" {
  command = plan

  assert {
    condition = (
      toset(keys(output.zone_ids)) == toset(keys(output.public_dns)) &&
      length(output.zone_ids) == 3 &&
      alltrue([for name, zone in output.public_dns :
        local.public_zones[name].name == name && length(toset(zone.ns)) == 4 && length(zone.mx) == 5
      ])
    )
    error_message = "Keep original zone handles, NS and MX together."
  }
}

run "explicit_empty_map" {
  command = plan

  variables {
    zones = {}
  }

  assert {
    condition     = length(output.zone_ids) == 0
    error_message = "An empty input must leave DNS empty."
  }
}

run "independent_zones" {
  command = plan

  variables {
    zones = {
      primary   = { name = "primary.test" }
      secondary = { name = "secondary.test" }
    }
  }

  assert {
    condition     = toset(keys(output.zone_ids)) == toset(["primary", "secondary"])
    error_message = "Both zone handles must be preserved."
  }
}
