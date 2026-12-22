output "droplet_id" {
  description = "ID of the DigitalOcean Droplet."
  value       = digitalocean_droplet.this.id
}

output "droplet_name" {
  description = "Name of the DigitalOcean Droplet."
  value       = digitalocean_droplet.this.name
}

output "public_ip_address" {
  description = "Static Reserved IPv4 address assigned to the Droplet."
  value       = digitalocean_reserved_ip.this.ip_address
}

output "droplet_ipv4_address" {
  description = "Default ephemeral public IPv4 address of the Droplet."
  value       = digitalocean_droplet.this.ipv4_address
}

output "private_ip_address" {
  description = "Private VPC IPv4 address of the Droplet."
  value       = digitalocean_droplet.this.ipv4_address_private
}

output "vpc_id" {
  description = "ID of the VPC created for the Droplet."
  value       = digitalocean_vpc.this.id
}

output "firewall_id" {
  description = "ID of the Cloud Firewall attached to the Droplet."
  value       = digitalocean_firewall.this.id
}

output "project_resource_urns" {
  description = "DigitalOcean Project-assignable resource URNs owned by this module."
  value = [
    digitalocean_droplet.this.urn,
    digitalocean_reserved_ip.this.urn,
  ]
}
