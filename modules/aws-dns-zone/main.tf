# A public Route 53 hosted zone.
#
# Delegation (NS records at the registrar) is NOT managed here: the registrar
# is outside this repository, so the name servers are exposed as an output and
# wired up by hand once, at zone creation time.
resource "aws_route53_zone" "this" {
  name          = var.name
  comment       = var.comment
  force_destroy = var.force_destroy

  tags = merge(
    {
      Name      = var.name
      ManagedBy = "home-cloud-tofu"
    },
    var.tags,
  )
}
