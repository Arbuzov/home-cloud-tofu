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
* Credentials supplied through the environment, never through `.tfvars`:
  * AWS — `AWS_PROFILE` or `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`
  * GCP — `GOOGLE_APPLICATION_CREDENTIALS` pointing at a service-account key
  * Selectel / OpenStack — the standard `OS_*` environment variables for the
    project-scoped service user (`OS_AUTH_URL`, `OS_PROJECT_ID`, `OS_USERNAME`,
    `OS_PASSWORD`, `OS_USER_DOMAIN_NAME`, `OS_REGION_NAME` — exact set depends
    on the auth method)

## Usage

```powershell
Copy-Item backend.hcl.example backend.hcl             # fill in the state bucket
cd stacks/dns
Copy-Item prod.auto.tfvars.example prod.auto.tfvars   # then fill in real values
tofu init -backend-config=../../backend.hcl
tofu plan
tofu apply
```

`prod.auto.tfvars` is gitignored. It holds the values that must not be
published: live IP addresses, project identifiers, account numbers.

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
