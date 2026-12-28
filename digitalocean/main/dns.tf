# Porkbun DNS records for exokomodo.com. Porkbun's 4 built-in apex NS records are omitted.
locals {
  dns_records = {
    "@/A/185.199.108.153" = {
      type    = "A"
      content = "185.199.108.153"
      ttl     = 600
    }
    "@/A/185.199.109.153" = {
      type    = "A"
      content = "185.199.109.153"
      ttl     = 600
    }
    "@/A/185.199.110.153" = {
      type    = "A"
      content = "185.199.110.153"
      ttl     = 600
    }
    "@/A/185.199.111.153" = {
      type    = "A"
      content = "185.199.111.153"
      ttl     = 600
    }
    "drakon/CNAME" = {
      subdomain = "drakon"
      type      = "CNAME"
      content   = "exokomodo.github.io"
      ttl       = 600
    }
    "edu/CNAME" = {
      subdomain = "edu"
      type      = "CNAME"
      content   = "exokomodo.github.io"
      ttl       = 600
    }
    "komodo-docs/CNAME" = {
      subdomain = "komodo-docs"
      type      = "CNAME"
      content   = "exokomodo.github.io"
      ttl       = 600
    }
    "services.edu/CNAME" = {
      subdomain = "services.edu"
      type      = "CNAME"
      content   = "edu-wfzrb.ondigitalocean.app"
      ttl       = 600
    }
    "vigil/A" = {
      subdomain = "vigil"
      type      = "A"
      content   = module.droplet.public_ip_address
      ttl       = 600
    }
    "vigil-trial/A" = {
      subdomain = "vigil-trial"
      type      = "A"
      content   = module.vigil_server.public_ip_address
      ttl       = 600
    }
    "www/CNAME" = {
      subdomain = "www"
      type      = "CNAME"
      content   = "exokomodo.github.io"
      ttl       = 600
    }
    "@/TXT/clojars" = {
      type    = "TXT"
      content = "clojars exokomodo"
      ttl     = 600
    }
    "_github-pages-challenge-exokomodo/TXT" = {
      subdomain = "_github-pages-challenge-exokomodo"
      type      = "TXT"
      content   = "7dab258a56d3ec84c197e4e4b80b66"
      ttl       = 600
    }
  }
}

resource "porkbun_dns_record" "this" {
  for_each = local.dns_records

  domain    = "exokomodo.com"
  subdomain = try(each.value.subdomain, null)
  type      = each.value.type
  content   = each.value.content
  ttl       = each.value.ttl
}
