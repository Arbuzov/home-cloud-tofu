# Cutover runbook

The public hostname resolves to exactly one hop at a time, selected by the
`dns_target` variable in `stacks/vpn-cascade`.

## Failing over

Two values move together. In the normal posture the origin admits only the
relay, so pointing clients straight at the origin also means widening its
firewall in the same apply:

```powershell
cd stacks/vpn-cascade
# edit prod.auto.tfvars:
#   dns_target           = "origin"
#   origin_allowed_cidrs = ["0.0.0.0/0"]   # clients now connect directly
tofu plan
tofu apply
```

Failing back is the reverse: `dns_target = "relay"` and narrow
`origin_allowed_cidrs` to the relay address again.

With a 60-second TTL the change propagates in about a minute. Verify against a
resolver that is not the local one:

```powershell
nslookup vpn.example.com 8.8.8.8
```

## Why the record is not managed in stacks/dns

The zone outlives every project; the record does not. Keeping the record next
to the thing it points at means destroying the cascade also removes its DNS,
and no stack ever needs write access to another stack's resources.

## What this repository does not manage

* Proxy configuration and key material — it lives outside git entirely.
* OS-level provisioning — that belongs to the Ansible repository.
* Registrar delegation — the name servers are an output; wiring them up at the
  registrar is a one-time manual step.

## Ordering traps

**Bringing the cascade up is two applies, not one.** The relay's floating IP
does not exist until the first apply allocates it, and `origin_allowed_cidrs`
is a plain variable — so the first apply runs with the origin open
(`0.0.0.0/0`), and a second apply narrows it to the relay address once that
address is known.

**Tearing the relay down is the mirror image.** Destroying the relay while the
origin firewall still allows only the relay leaves the origin reachable by
nobody. Widen the firewall first, then destroy.
