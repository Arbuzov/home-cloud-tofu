# Local playground

Run `./lab.ps1` from the repository root with PowerShell 7 and OpenTofu 1.10
or newer. With no arguments it plans a change. Only `apply` and `destroy`
change LocalStack, and both prompt for confirmation.

## Setup

The launcher installs the locked providers from `.local/providers/` or the
existing `stacks/vpn-cascade/.terraform/providers/` directory. It stops if
packages are missing. To prepare a fresh machine, copy a trusted provider
mirror for its OS and architecture into `.local/providers/`. An optional
**online** way to build the mirror from the lock file on a connected host is
`tofu -chdir=stacks/vpn-cascade providers mirror ../../.local/providers`.
This downloads provider packages. Keep the lock files under version control.

```powershell
./lab.ps1 init
if (!(Test-Path .local/variables/lab.tfvars.json)) {
  Copy-Item stacks/lab/lab.tfvars.json.example .local/variables/lab.tfvars.json
}
./lab.ps1 test
```

Set `localstack_ip` in the local copy to the emulator's loopback or private
IPv4 address. The gateway must serve HTTP on port 4566. Use a trusted LAN.
The launcher checks Route 53 health without following redirects or using a
proxy. It clears inherited cloud credentials, CLI flags, variable overrides
and logging settings in the child process. The AWS provider uses dummy keys.
Proxy settings only apply to clients that honor them. For enforced network
isolation, use a firewall.

## Try a DNS change

1. Run `./lab.ps1 plan` and review the zone and records.
2. Run `./lab.ps1 apply`. Inspect the zone in the emulator's Route 53 view.
3. In `.local/variables/lab.tfvars.json`, change `records.vpn.target` from `relay` to
   `origin` and set its TTL to 120. Add a label to `records` to try a new host.
4. Plan and apply again. A second plan should report no changes.
5. Run `./lab.ps1 destroy` to remove only the resources in the lab state.

The lab uses the same Route 53 modules as the live stacks. It owns a
separate zone under `.test` and points A records at documentation IPs.
Choose a unique `zone_label` for each copy. No registrar or LAN DNS changes
are involved. LocalStack sees the names and values you choose.

The [local backend](https://opentofu.org/docs/language/settings/backends/local/)
stores state in `.local/state/lab/terraform.tfstate`. Initialization metadata
lives in `.local/lab/data/`. An emulator reset may erase records. Inspect
a fresh plan before reapplying. Keep the same endpoint until cleanup. Do
not point existing state at a different emulator.

## Experiment with all three providers

`./lab.ps1 test` needs no running emulator. It tests the actual DNS and
VPN stack configurations with [OpenTofu mock providers](https://opentofu.org/docs/cli/commands/test/).
The tests check public DNS, independent zone handles, provider profiles,
the Selectel relay, direct routing to GCP and invalid inputs.
They exercise configuration logic. Provider permissions, quotas and live
API behavior need separate checks.

For example, save this as `.local/variables/tests/vpn-cascade.tfvars.json` and run
`./lab.ps1 test -Verbose` to inspect the simulated resources.

```json
{
  "gcp_network_tier": "STANDARD",
  "dns_ttl": 60
}
```

Use synthetic data only. Test cases set their own inputs for the scenarios
they check. Edit the fixtures in `stacks/*/tests/sandbox.tftest.hcl` to change
those cases. Keep all providers mocked. The launcher copies the stack
sources and tests into disposable `.local/aws/` and `.local/vpn-cascade/`
roots, excluding live backend files, overrides and automatic inputs. If you
split a stack into more files, update the file list in `lab.ps1`.

## Privacy and live state

* Keep endpoints, personal inventories, logs and exported plans under
  `.local/`. A local state file or a saved plan may contain cleartext
  values even when console output hides them. Review the staged diff and
  run `git ls-files --cached --ignored --exclude-standard` before publishing.
  Ignore rules do not protect tracked files or forced additions.
* Zone handles are public domain names. Keep service-specific values
  private. Selectel rule handles use indices. See [state and migration](clouds.md#state-and-migration).
* The live stacks still have their own backend selections. Running OpenTofu
  directly there can contact external services. The launcher never performs
  state migration or runs a live plan.
