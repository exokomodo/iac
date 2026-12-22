module "droplet" {
  source = "../../modules/droplet"

  name                 = var.droplet_name
  region               = var.region
  vpc_ip_range         = var.vpc_ip_range
  droplet_size         = var.droplet_size
  admin_username       = var.droplet_admin_username
  ssh_key_fingerprints = [digitalocean_ssh_key.operator.fingerprint]
  allowed_ssh_cidrs    = var.allowed_ssh_cidrs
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
