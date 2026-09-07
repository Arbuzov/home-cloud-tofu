# home-cloud-tofu

[![tofu](https://github.com/Arbuzov/home-cloud-tofu/actions/workflows/tofu.yml/badge.svg)](https://github.com/Arbuzov/home-cloud-tofu/actions/workflows/tofu.yml)

OpenTofu monorepo describing the **cloud footprint** of my personal lab: the
resources I rent from public providers, as opposed to the bare-metal Raspberry
Pi cluster.

Layer map of the lab:

| Repository            | Responsibility                       |
| --------------------- | ------------------------------------ |
| `home-k8s-ansible`    | bare metal / OS                      |
| `home-k8s-argo`       | *what* is deployed into the cluster  |
| `home-k8s-helm`       | *how* it is deployed                 |
| **`home-cloud-tofu`** | **what is rented outside the house** |

## Layout

```text
modules/          reusable building blocks, no live values
  aws-dns-zone/     Route 53 hosted zone
  aws-dns-record/   Route 53 record set
  gcp-micro-vm/     e2-micro instance + static IP + firewall
  selectel-vds/     OpenStack instance on Selectel (server, volume, floating IP)

stacks/           one state file per stack
  dns/              Route 53 hosted zones — foundation shared by every stack
  vpn-cascade/      VPN origin (GCP) + relay (Selectel) + their DNS records
```

Every stack owns an independent state file, so applying one project can never
plan or destroy another. Stacks consume zones from `dns/` by **data source**
(`data "aws_route53_zone"`, looked up by name) rather than by remote state, to
keep coupling low.

## Requirements

* OpenTofu **>= 1.10** — the S3 backend uses native locking (`use_lockfile`),
  no DynamoDB table required.
* Credentials, by default, come from the environment:
  * AWS — `AWS_PROFILE` or `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`
  * GCP — `GOOGLE_APPLICATION_CREDENTIALS` pointing at a service-account key
  * Selectel / OpenStack — the standard `OS_*` environment variables for the
    project-scoped service user (`OS_AUTH_URL`, `OS_PROJECT_ID`, `OS_USERNAME`,
    `OS_PASSWORD`, `OS_USER_DOMAIN_NAME`, `OS_REGION_NAME` — exact set depends
    on the auth method)

  AWS also accepts `aws_access_key_id` / `aws_secret_access_key` as tofu
  variables, so a single gitignored `creds.tfvars` at the repo root can supply
  every stack's **providers**: `Copy-Item creds.tfvars.example creds.tfvars`,
  fill it in, then add `-var-file=../../creds.tfvars` to `plan`/`apply`. Leave
  it unset and both stacks fall back to the environment. The environment stays
  the recommended default — long-lived keys on disk are a convenience, and a
  saved plan embeds them in cleartext whatever `sensitive` says.

  The S3 **backend is a separate credential chain**. It is configured at `init`
  time, before variables exist, so `-var-file` never reaches it: with an empty
  chain it walks all the way down to EC2 IMDS and fails with *"No valid
  credential sources found"*. Feed it one of these instead:

  * `access_key` / `secret_key` in the gitignored `backend.hcl` — one file for
    the bucket and its credentials, which is what `Usage` below assumes, or
  * `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` in the environment, or
  * `profile = "..."` in `backend.hcl` plus a matching `~/.aws/credentials`.

  `skip_credentials_validation` is not a way out — it only skips the STS check,
  while every S3 request is still SigV4-signed and needs a key pair. LocalStack
  accepts any pair, but the pair has to exist.

## Usage

```powershell
Copy-Item backend.hcl.example backend.hcl             # state bucket + its own creds
cd stacks/dns
Copy-Item prod.auto.tfvars.example prod.auto.tfvars   # then fill in real values
tofu init -backend-config=../../backend.hcl
tofu plan
tofu apply
```

`prod.auto.tfvars` is gitignored. It holds the values that must not be
published: live IP addresses, project identifiers, account numbers.

### Dry-running against a local AWS implementation

Both layers can be pointed at LocalStack (or any S3-compatible endpoint)
without touching a tracked file, because the host is a live identifier and
belongs in the gitignored config:

* **state** — `endpoints = { s3 = "..." }` plus the `skip_*` switches in
  `backend.hcl`; a key set there overrides the same key in `backend.tf`, so
  nothing in the stack needs editing.
* **providers** — `aws_endpoint_url` in `creds.tfvars`, which redirects STS and
  Route 53 for that run. Left unset, the providers hit real AWS.

Both files ship as `*.example` with the switches commented out and
`http://localhost:4566` as the placeholder.

To drop S3 altogether for a throwaway plan, add a gitignored
`stacks/<name>/backend_override.tf` declaring `backend "local"` — the backend
*type* is the block label, so `-backend-config` cannot change it, but an
override file can. See `backend.hcl.example`.

## Adding a new project

1. `mkdir stacks/<name>`
2. Copy `versions.tf`, `backend.tf`, `providers.tf` from an existing stack and
   change the backend `key` to `home-cloud/<name>/terraform.tfstate`.
3. Reuse `modules/`; add a new module only when a shape repeats across stacks.

## Conventions

* Providers are configured in **stacks**, never inside modules.
* No live IP address, hostname, project ID or account number is committed.
  Placeholders live in `*.example` files.
* `tofu fmt -recursive` and `tofu validate` are enforced in CI.
