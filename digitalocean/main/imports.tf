# Adopts the live exokomodo.com records, previously managed by jamesaorson/iac.
# This file can be deleted once applied.
import {
  for_each = {
    "@/A/185.199.108.153"                   = "377699686_exokomodo.com_A"
    "@/A/185.199.109.153"                   = "377699730_exokomodo.com_A"
    "@/A/185.199.110.153"                   = "377699743_exokomodo.com_A"
    "@/A/185.199.111.153"                   = "377699759_exokomodo.com_A"
    "drakon/CNAME"                          = "485556059_exokomodo.com_CNAME"
    "edu/CNAME"                             = "377703144_exokomodo.com_CNAME"
    "komodo-docs/CNAME"                     = "426886212_exokomodo.com_CNAME"
    "services.edu/CNAME"                    = "390727562_exokomodo.com_CNAME"
    "www/CNAME"                             = "377700494_exokomodo.com_CNAME"
    "@/TXT/clojars"                         = "532631970_exokomodo.com_TXT"
    "_github-pages-challenge-exokomodo/TXT" = "377725127_exokomodo.com_TXT"
  }
  to = porkbun_dns_record.this[each.key]
  id = each.value
}
