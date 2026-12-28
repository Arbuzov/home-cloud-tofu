terraform {
  required_version = ">= 1.10.0"
}

# OpenStack configuration from the existing design. The Selectel account
# has not yet been inventoried, so these are proposed defaults.
output "relay" {
  value = {
    region            = "ru-7"
    availability_zone = "ru-7a"
    flavor_name       = "SL1.1-1024"
    image_name        = "Debian 12 64-bit"
    volume_type       = "universal.ru-7a"
    volume_size_gb    = 10
  }
}
