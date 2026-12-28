# Public delegation and mail routing observed through DNS. Neither NS nor
# MX is owned by a record resource here. The provider assigns zone NS.
locals {
  delegation = {
    "whitediver.com" = [
      "ns-1472.awsdns-56.org",
      "ns-1639.awsdns-12.co.uk",
      "ns-212.awsdns-26.com",
      "ns-542.awsdns-03.net",
    ]
    "arbuzov.info" = [
      "ns-104.awsdns-13.com",
      "ns-1078.awsdns-06.org",
      "ns-1735.awsdns-24.co.uk",
      "ns-632.awsdns-15.net",
    ]
    "arbuzova.info" = [
      "ns-1018.awsdns-63.net",
      "ns-1239.awsdns-26.org",
      "ns-1952.awsdns-52.co.uk",
      "ns-248.awsdns-31.com",
    ]
  }

  mail_exchangers = [
    "0 aspmx.l.google.com",
    "10 alt1.aspmx.l.google.com",
    "20 alt2.aspmx.l.google.com",
    "30 aspmx3.googlemail.com",
    "40 aspmx2.googlemail.com",
  ]

  public_zones = {
    for domain in keys(local.delegation) : domain => {
      name    = domain
      comment = domain == "whitediver.com" ? "Primary personal domain" : "Managed by home-cloud-tofu"
    }
  }
}

output "public_dns" {
  description = "Observed NS and MX records. No live account identifiers."
  value = {
    for domain, nameservers in local.delegation : domain => {
      ns = nameservers
      mx = local.mail_exchangers
    }
  }
}
