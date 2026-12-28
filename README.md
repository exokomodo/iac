# iac

Exokomodo DigitalOcean and Porkbun DNS infrastructure managed with Terraform.

See [AGENTS.md](AGENTS.md) for coding standards, Makefile rules, and CI conventions.

## Layout

```text
digitalocean/main/   root module provisioning the Droplet in the existing project
modules/droplet/     reusable Droplet module (VPC, Reserved IP, Cloud Firewall, cloud-init)
bootstrap/           private DigitalOcean Spaces state bucket script and recovery docs
.github/workflows/   check, plan, apply, and CodeQL (actions) workflows
```

## What is deployed

`digitalocean/main/` provisions:

- Dedicated operator SSH key (`~/.ssh/id_exokomodo_do.pub`)
- Ubuntu 24.04 x64 Droplet (`vigil`, `s-1vcpu-2gb`, `nyc3`) with monitoring enabled
- Dedicated VPC (`10.201.0.0/20`)
- Static Reserved IP (`prevent_destroy = true`)
- Cloud Firewall allowing inbound TCP `22` (SSH), `80` (HTTP), and `443` (HTTPS), plus explicit outbound TCP/UDP/ICMP
- Porkbun DNS records for `exokomodo.com` (`digitalocean/main/dns.tf`)
- A second Ubuntu 24.04 Droplet (`vigil-trial`, `s-1vcpu-1gb`) with its own VPC (`10.203.0.0/20`), Reserved IP and
  firewall, for a trial of `vigil-server` at `vigil-trial.exokomodo.com` (`digitalocean/main/vigil-server.tf`)

The Droplets and Reserved IPs are assigned to the existing `exokomodo` DigitalOcean Project, which is
looked up by name and not managed here.

Cloud-init creates the non-root sudo user `exokomodo`, copies the authorized SSH key, disables SSH
password authentication and interactive auth, sets `PermitRootLogin prohibit-password`, and installs
`unattended-upgrades`.

## Getting started

Prerequisites:

```bash
brew install terraform tflint jq make node
npm ci
```

On macOS use `gmake` instead of `make` (macOS ships GNU Make 3.81, and the Makefile requires 3.82+
for `.ONESHELL:`).

### 1. Configure local credentials

Copy `.env.template` to `.env` (gitignored) and populate your DigitalOcean and Porkbun credentials:

```bash
cp .env.template .env
```

See `.env.template` for links and recommended custom PAT scopes. For Porkbun, also enable
**API Access** for `exokomodo.com` in Porkbun Domain Management.

### 2. Bootstrap the remote state Space (once)

```bash
gmake bootstrap
gmake bootstrap/doctor
```

See [bootstrap/README.md](bootstrap/README.md) for details and state recovery instructions.

### 3. Plan and verify locally

```bash
gmake init
gmake plan
gmake plan/show
gmake check
```

### 4. Set the GitHub environment secrets

Do this before pushing to `main`, because a push to `main` applies. With `.env` filled in:

```bash
gh api -X PUT repos/exokomodo/iac/environments/production
gh secret set --env production --env-file .env --repo exokomodo/iac
gh secret list --env production --repo exokomodo/iac
```

### 5. Apply through CI

Push or merge to `main`. `.github/workflows/apply.yml` plans and applies in a single job using the
`production` environment secrets (`DIGITALOCEAN_TOKEN`, `SPACES_ACCESS_KEY_ID`,
`SPACES_SECRET_ACCESS_KEY`, `PORKBUN_API_KEY`, and `PORKBUN_SECRET_KEY`).

## Connecting to the Droplet

After `apply.yml` completes, print the outputs and SSH in with the dedicated key:

```bash
gmake init
gmake output
ssh -i ~/.ssh/id_exokomodo_do exokomodo@<droplet_public_ip>
```
