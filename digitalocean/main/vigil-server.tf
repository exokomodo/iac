# Droplet for a trial of vigil-server (exokomodo/vigil#639).
#
# It is separate from the website Droplet on purpose. The websites are deployed by CI over SSH as a user with
# passwordless sudo, and whoever has root on this Droplet can read the records of the people who use Vigil. Never add
# a deploy key here.
#
# Only the machine, its firewall and its name are managed here. vigil-server, Caddy and the backups are set up on the
# Droplet as docs/self-hosting.md in exokomodo/vigil says. The database and the server's keys are on its disk, so
# replacing the Droplet loses them. Read the plan for "must be replaced" before merging a change to the module.
resource "digitalocean_ssh_key" "vigil_server_setup" {
  name       = "exokomodo-iac-vigil-server-setup"
  public_key = var.vigil_server_setup_ssh_public_key
}

module "vigil_server" {
  source = "../../modules/droplet"

  name           = var.vigil_server_name
  region         = var.region
  vpc_ip_range   = var.vigil_server_vpc_ip_range
  droplet_size   = var.vigil_server_droplet_size
  admin_username = var.droplet_admin_username
  # DigitalOcean replaces a Droplet when this list changes. Change keys on the machine instead.
  ssh_key_fingerprints = [
    digitalocean_ssh_key.operator.fingerprint,
    digitalocean_ssh_key.vigil_server_setup.fingerprint,
  ]
  allowed_ssh_cidrs = var.allowed_ssh_cidrs
  # Caddy answers on 80 for certificates and redirects, and on 443. vigil-server listens on loopback only.
  extra_inbound_rules = [
    {
      protocol         = "tcp"
      port_range       = "80"
      source_addresses = ["0.0.0.0/0", "::/0"]
    },
    {
      protocol         = "tcp"
      port_range       = "443"
      source_addresses = ["0.0.0.0/0", "::/0"]
    },
  ]
  tags = local.tags
}
