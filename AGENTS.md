# Terraform Coding Standards

This repository manages Exokomodo DigitalOcean infrastructure using Terraform (`digitalocean`
provider), with remote state in a private, versioned DigitalOcean Space (`exokomodo-tfstate`).

The DigitalOcean account is shared with another IaC repository, so resource names, VPC ranges, and
SSH keys must not collide with resources outside this repo. Resources are assigned to the existing
`exokomodo` DigitalOcean Project, which is looked up with a data source and not managed here.

## General guidance

Follow the conventions enforced by the formatting and linting configuration. When in doubt, do what
`gmake check` (or `make check` on Linux) tells you.

## File layout

```text
digitalocean/main/   default root module, one state file (digitalocean/main.tfstate)
modules/droplet/     shared Droplet module (VPC, Reserved IP, Cloud Firewall, cloud-init)
bootstrap/           script creating the private Spaces bucket for Terraform state
.github/workflows/   check on PRs/main, plan on PRs, apply on push to main, CodeQL
```

Every directory under `digitalocean/` containing `backend.tf` is a root module selected by
`STACK=<name>`.

Inside a module, each resource type gets its own file named after the type minus the provider
prefix: `digitalocean_droplet` goes in `compute.tf`, VPC / Reserved IP / Firewall go in
`network.tf`. Supporting files stay single-purpose:

- `backend.tf` — `terraform` block for a **root** module (`required_version`,
  `required_providers`, and `backend "s3"`).
- `main.tf` — `locals` and account-level glue in a root module; the `terraform` block and locals
  in a **shared** module (no backend block).
- `providers.tf` — provider blocks.
- `variables.tf`, `outputs.tf`, `imports.tf` (`import` blocks).

Shared modules declare version constraints as floors (`>= 2.50`); root modules pin versions
(`~> 2.113`).

## Use the Makefile, not bare `terraform`

Run all commands from the repository root. On macOS, use `gmake` (`brew install make`) because
`/usr/bin/make` is 3.81 and `.ONESHELL:` requires GNU Make 3.82+.

```bash
gmake                      # help: every target with descriptions
gmake stacks               # list stacks available to STACK=
gmake bootstrap            # create private Spaces state bucket (idempotent)
gmake bootstrap/doctor     # read-only check of bucket ACL, versioning, and state object
gmake init                 # terraform init -reconfigure
gmake plan                 # write planfile.tfplan (-lock=false)
gmake plan/show            # print the saved plan
gmake output               # show terraform outputs
gmake validate             # validate (needs init first)
gmake check                # format + lint + markdown + validate (no credentials)
gmake lock                 # regenerate four-platform provider lock file
gmake format               # rewrite HCL in canonical format
```

`gmake plan` always passes `-lock=false` (read-only) and preserves exit code 2 (`changes present`
when `-detailed-exitcode` is passed). Apply targets do not pass `-lock=false`.

## Credentials and `.env`

Copy `.env.template` to `.env` (gitignored) and populate:

- `DIGITALOCEAN_TOKEN` — custom-scoped Personal Access Token
- `SPACES_ACCESS_KEY_ID` — Full Access Spaces access key
- `SPACES_SECRET_ACCESS_KEY` — matching Spaces secret key

Both the Makefile and `bootstrap/digitalocean-state.bash` read `.env` safely line-by-line without
`source`/`eval` and without overwriting variables already set in the environment. The Makefile maps
`SPACES_*` to `AWS_*` automatically for Terraform's `s3` backend.

Never commit `.env`, `*.tfplan`, `*.tfstate*`, `generated.tf`, `.terraform/`, or `node_modules/`.
Never put credentials into `.tf` files or `TF_VAR_*` variables.

## CI

Four workflows live in `.github/workflows/`:

| Workflow | Trigger | What it does |
| --- | --- | --- |
| `check.yml` | PR to `main`, push to `main`, manual | `make check/format`, `check/lint`, `check/markdown`, `check/validate` (no credentials) |
| `plan.yml` | PR to `main` | Runs `make init` + `make plan`, writes job summary and sticky PR comment |
| `apply.yml` | push to `main`, manual | Plans and applies in one job using `production` environment secrets |
| `codeql.yml` | PR to `main`, push to `main`, weekly, manual | CodeQL on `actions` only (workflows; CodeQL has no HCL analyzer) |

`plan.yml` and `apply.yml` read `DIGITALOCEAN_TOKEN`, `SPACES_ACCESS_KEY_ID`, and
`SPACES_SECRET_ACCESS_KEY` from the `production`
GitHub environment. DigitalOcean does not offer native GitHub Actions OIDC federation.

Never upload a planfile as a workflow artifact: it embeds configuration and state, and artifacts in
a public repo can be downloaded by any signed-in GitHub user.

`apply.yml` uses `cancel-in-progress: false` so an apply is never interrupted mid-flight.

## Lock file policy

`.terraform.lock.hcl` **is** committed and covers four platforms (`linux_amd64`, `linux_arm64`,
`darwin_amd64`, `darwin_arm64`). A bare `terraform init` on one machine shrinks it to that host's
platform; regenerate with `gmake lock` whenever adding or bumping a provider.

## Linting

- **HCL**: `.tflint.hcl` runs the full `terraform` ruleset (`preset = "all"`) strictly. Fix
  findings instead of disabling rules.
- **Markdown**: `markdownlint-cli2` enforces `.markdownlint.yaml` (two-space indents, 120-column
  prose, tables exempt). Run `gmake fix/markdown` for auto-fixable issues.
- **Formatting**: `terraform fmt -recursive` via `gmake format` / `gmake check/format`.

## Plan locally, apply through CI

State is shared. Plan locally to review changes, then merge to `main` so `apply.yml` plans and
applies from a reviewed commit. Avoid running `gmake apply-*` or `gmake destroy` locally unless
explicitly intended for recovery.
