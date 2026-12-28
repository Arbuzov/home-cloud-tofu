# Read-only inventory

Run `./lab.ps1 inventory` at the repository root. It reads the private
`.local/inventory/observations.tfvars.json` snapshot and prints the number
of observations by cloud and evidence source. It requires no cloud
credentials, provider plugins or running emulator. The inventory root has
no resources or data sources. The command runs a local plan without
refreshing, saving a plan, importing resources or applying changes.

A single resource can have more than one observation. Zero observations
means coverage is unknown. A DNS delegation alone cannot establish
ownership of a hosted zone. A successful TCP probe cannot identify the
underlying VM or its firewall configuration.

## Snapshot format

Keep the local report, source extracts, identifiers and partial inputs
under `.local/inventory/`. Do not store keys, tokens, startup scripts or
full provider responses there. Use one object per observation. This
example uses synthetic data.

```json
{
  "observations": [
    {
      "cloud": "aws",
      "kind": "dns_delegation",
      "source": "dns",
      "observed_at": "2026-01-01T00:00:00Z",
      "attributes": {
        "name": "example.test",
        "nameservers": "ns1.example.test, ns2.example.test"
      }
    }
  ]
}
```

Use `aws`, `gcp` or `selectel` for the cloud and an RFC 3339 timestamp.
Use `api` and `console` for resource listings from the provider, `dns`
for DNS responses, `monitoring` for metrics or probes, and `configuration`
for local declarations. Include the query window in the source extract
when relying on historical metrics.

The command checks the saved snapshot offline. It does not refresh the
observations. Compare new evidence with the private report before updating
working stack inputs. Keep partial inputs out of the live stack directories
to prevent automatic loading. Run `./lab.ps1 test` to check the synthetic
fixtures without reading the inventory.
