run "relay_profile" {
  command = plan

  assert {
    condition     = startswith(output.relay.availability_zone, output.relay.region) && endswith(output.relay.volume_type, ".${output.relay.availability_zone}")
    error_message = "The relay and root volume must use the same availability zone."
  }
}
