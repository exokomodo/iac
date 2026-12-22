resource "digitalocean_droplet" "this" {
  name       = var.name
  region     = var.region
  size       = var.droplet_size
  image      = var.image
  vpc_uuid   = digitalocean_vpc.this.id
  ssh_keys   = var.ssh_key_fingerprints
  monitoring = true
  tags       = var.tags
  user_data  = local.setup_script
}
