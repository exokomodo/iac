# This repo is greenfield, so the gate starts strict and stays strict. Every rule in the
# Terraform ruleset stays enabled — documented variables and outputs, no unused
# declarations, required version constraints, standard module structure — because a rule
# that is cheap to satisfy on the first file is expensive to retrofit on the hundredth.

plugin "terraform" {
    version = "0.15.0"
    source  = "github.com/terraform-linters/tflint-ruleset-terraform"
    enabled = true
    preset  = "all"
}

rule "terraform_deprecated_interpolation" {
    enabled = true
}

rule "terraform_naming_convention" {
    enabled = true
}
