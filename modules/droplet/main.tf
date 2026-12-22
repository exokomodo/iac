# Reusable DigitalOcean Droplet module with a dedicated VPC, static Reserved IP,
# default-deny Cloud Firewall (SSH + optional extra rules), and cloud-init hardening.
terraform {
  required_version = ">= 1.16"

  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = ">= 2.50"
    }
  }
}

locals {
  setup_script = templatefile("${path.module}/templates/setup-droplet.bash.tftpl", {
    admin_username = var.admin_username
  })
}
