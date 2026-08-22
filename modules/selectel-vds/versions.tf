terraform {
  required_version = ">= 1.10.0"

  required_providers {
    # Selectel cloud servers ARE OpenStack — the instance, its volume and its
    # floating IP all come from the OpenStack provider.
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 3.0"
    }
  }
}
