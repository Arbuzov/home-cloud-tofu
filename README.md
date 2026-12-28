# home-cloud-tofu

[![tofu](https://github.com/Arbuzov/home-cloud-tofu/actions/workflows/tofu.yml/badge.svg)](https://github.com/Arbuzov/home-cloud-tofu/actions/workflows/tofu.yml)

OpenTofu configuration for the resources my home lab rents from public
cloud providers.

[![VPN routes through Selectel and Google Cloud, AWS DNS, storage and the local lab](docs/infrastructure.svg)](docs/infrastructure.svg)

The Selectel relay profile is provisional. The [cloud inventory](docs/clouds.md)
explains which settings have been verified.

| Repository            | Responsibility                       |
| --------------------- | ------------------------------------ |
| `home-k8s-ansible`    | bare metal / OS                      |
| `home-k8s-argo`       | *what* is deployed into the cluster  |
| `home-k8s-helm`       | *how* it is deployed                 |
| **`home-cloud-tofu`** | **what is rented outside the house** |

## Layout

| Directory | Responsibility |
| --- | --- |
| [stacks/aws](stacks/aws) | Route 53 zones and observed public NS and MX records |
| [stacks/gcp](stacks/gcp) | Compute profile, observed storage and firewall settings |
| [stacks/selectel](stacks/selectel) | Proposed relay profile for OpenStack |
| [stacks/vpn-cascade](stacks/vpn-cascade) | GCP origin, Selectel relay and the service DNS record |
| [stacks/lab](stacks/lab) | Disposable LocalStack DNS under `.test` |
| [stacks/inventory](stacks/inventory) | Offline review of the private inventory |
| [modules](modules) | Reusable Route 53, Compute Engine and OpenStack resources |

The AWS root manages the hosted zones. The cascade looks up its zone by
name and owns its A record. It consumes GCP and Selectel settings as local
modules. Those directories have no credentials or resources of their own.
The compute resources keep their existing addresses under `module.origin`
and `module.relay`.

## Start locally

Use PowerShell 7 and OpenTofu >= 1.10. Run commands from the repo root.
The [lab guide](docs/lab.md) describes the offline provider mirror.

```powershell
./lab.ps1 init
./lab.ps1 test
if (!(Test-Path .local/variables/lab.tfvars.json)) {
  Copy-Item stacks/lab/lab.tfvars.json.example .local/variables/lab.tfvars.json
}
# Set localstack_ip in the local copy.
./lab.ps1 plan
```

The test suite uses mocks or provider-free configurations. Lab plans,
applies and destroys target the dedicated emulator stack. Run
`./lab.ps1 inventory` to review a private [snapshot](docs/inventory.md)
offline. It reports counts by provider and evidence source.

## Public and private data

Public HCL contains the three public domain names, delegation, mail
routing, regions, VM sizes, disk settings and generic network policy.
Keep service hostnames, IP addresses, account and resource IDs, bucket
names, SSH logins, VPN ports and private DNS out of Git.

| Ignored path | Contents |
| --- | --- |
| `.local/credentials/` | Optional `creds.tfvars`, `backend.hcl`, profiles and keys |
| `.local/variables/` | LocalStack settings and private per-stack inputs |
| `.local/variables/tests/` | Synthetic overrides for the mocked test runs |
| `.local/inventory/` | Private observations, reports and partial inputs |
| `.local/state/lab/` | Sandbox state and backups |

Review the staged diff and run `git ls-files -ci --exclude-standard` before
publishing. The second command should return no files. Keep plans, logs and
state private even when the corresponding inputs are marked sensitive.

## Live stack boundaries

Direct OpenTofu commands in `stacks/aws` and `stacks/vpn-cascade` can reach
real accounts. The tracked S3 keys remain `home-cloud/dns/terraform.tfstate`
and `home-cloud/vpn-cascade/terraform.tfstate`. The directory rename leaves
the DNS key and zone map keys intact. A gitignored `backend_override.tf`
can select a local file instead. Verify which state is authoritative before
any initialization or import. Never initialize against an empty state as a
substitute for an existing deployment.

AWS providers can use `AWS_PROFILE` or AWS environment credentials. For
file-based credentials, copy [creds.tfvars.example](creds.tfvars.example)
to `.local/credentials/creds.tfvars` and pass it explicitly to the provider
with `-var-file`. The S3 backend uses its own credential chain at init time.
See [backend.hcl.example](backend.hcl.example). Redirecting AWS alone leaves
Google and OpenStack on their usual endpoints.

For the cascade, use `GOOGLE_APPLICATION_CREDENTIALS` and the OpenStack
`OS_*` environment variables. Keep the private copy of the
[example inputs](stacks/vpn-cascade/prod.auto.tfvars.example) in
`.local/variables/vpn-cascade.tfvars`. Its path from the cascade root is
`../../.local/variables/vpn-cascade.tfvars`. The lab never loads it.

Before managing an existing account, match the state to the resources,
review the [cutover guide](docs/cutover.md) and inspect all replacements.
CI checks formatting, validates the stacks, runs offline tests after
initialization and scans public configuration.
