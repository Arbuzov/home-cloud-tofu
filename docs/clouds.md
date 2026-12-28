# Cloud configuration

This public view separates observed infrastructure from proposed settings.
The private inventory contains the identifiers, exact access rules and
observation timestamps. No account credentials are needed to read the
profiles or run their tests.

## AWS

[Public DNS](../stacks/aws/public-dns.tf) is the default source for
`module.zone` in the AWS root. Each domain is also its existing state key.

| Public zone | Delegation | Mail |
| --- | --- | --- |
| whitediver.com | Route 53 | Google MX |
| arbuzov.info | Route 53 | Google MX |
| arbuzova.info | Route 53 | Google MX |

All three sets of NS and MX responses were checked through the local
resolver. Recursive DNS does not confirm account ownership or configured
TTLs. The public records are observations. The zone module does not
replace NS or write MX. Review the hosted zone IDs in the account before
adopting resources. An explicit `zones` input replaces the entire map,
including when the input is empty. The archived local DNS variables are
unnecessary for the public defaults.

## Google Cloud

The [GCP profile](../stacks/gcp/main.tf) covers the two projects inspected
in the console. The compute project has one e2-micro VM and a 30 GB
standard persistent boot disk. The reserved external IPv4 address uses
the Premium tier. The other project has two US multi-region Standard
buckets with fine-grained access control and soft delete. One bucket has
a lifecycle rule. The rule action and bucket contents were not inspected.

The cascade consumes the public compute profile. The reserved IP name differs
from the default derived from the VM name. Supply it through
`origin_address_name` in the private cascade inputs. Service ports and
source ranges also stay local. Set `origin_ports` explicitly in the
private inputs. The existing disk
is set to be deleted with the VM. The reusable module retains its
`auto_delete = false` safeguard. The observed firewall rules are recorded
separately from the narrower policies in the module. Review these
differences before adopting the VM or changing an address.

## Selectel

The [relay profile](../stacks/selectel/main.tf) describes the current
OpenStack design. Region, availability zone, flavor, image and volume
type are configuration defaults pending confirmation in Selectel.
A TCP probe only verifies endpoint reachability.

## State and migration

* The previous DNS directory was `stacks/dns`. Its successor is
  `stacks/aws`. Keep the existing backend key and original zone handles.
  The AWS provider for the zone stack uses the previous `us-east-1`
  setting. Its S3 backend keeps its separate `us-east-2` region.
* The cascade still owns compute resources and the service A record in
  one state. GCP and Selectel profiles are local inputs to that stack.
  Set `relay_client_cidr` explicitly in the local variables. The relay
  no longer assumes that all IPv4 clients should be admitted.
* Security group rule handles use positions (`ssh-0`, `proxy-0`). If
  existing state uses CIDRs or ports as keys, map the old addresses to
  the new handles before a live apply. Keep the private lists ordered.
* Earlier lab settings were in `.local/lab.tfvars.json`. They now live
  in `.local/variables/lab.tfvars.json`. Keep any previous sandbox state
  and backup together when moving to `.local/state/lab/`. Never point a
  live backend at the sandbox directory.
