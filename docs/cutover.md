# Cutover runbook

The cascade owns the service A record. Its `dns_target` selects one hop.
This procedure concerns the live stack. To rehearse the switch offline,
use the [mock tests](lab.md#experiment-with-all-three-providers).

## Before a change

Confirm which backend holds the current deployment and compare the
private inventory with its resource addresses. Check the existing record
and zone ID. An unmanaged record can be overwritten by the cascade.
Review [state and migration](clouds.md#state-and-migration) first.

## Failing over

1. In `.local/variables/vpn-cascade.tfvars`, keep `dns_target = "relay"`
   and add the intended client networks to `origin_allowed_cidrs`.
   Retain the relay address and keep SSH rules separate.
2. Verify direct connectivity from an allowed client before setting
   `dns_target = "origin"`. Review the DNS change separately.
3. Keep the relay reachable while clients still have its address
   cached. Confirm the new route works before retiring the old one.

To restore the relay, confirm that it can reach the origin. Set
`dns_target = "relay"` and retain the relay's address in the origin
allowlist. Account for cached DNS responses before removing access for
clients still connecting directly.

The normal TTL in the configuration is 60 seconds. Verify the effective
TTL and answers with a trusted resolver. Keep service hostnames and
resolver addresses local.

## Ordering

For a new relay, reserve or determine its address before admitting it
to the origin. Use a restricted temporary allowlist if building in
stages. Before retiring a relay, verify the alternate route and allow
time for DNS caches to expire.

## Ownership

The AWS stack owns zones. The cascade owns its service record. Removing
the cascade also removes that record. Registrar delegation, host
provisioning and proxy configuration are managed separately. Keep keys
and proxy configuration outside Git.
