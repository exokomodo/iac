output "droplet_id" {
  description = "ID of the running main Droplet."
  value       = module.droplet.droplet_id
}

output "droplet_name" {
  description = "Name of the running main Droplet."
  value       = module.droplet.droplet_name
}

output "droplet_public_ip" {
  description = "Static Reserved IPv4 address of the main Droplet."
  value       = module.droplet.public_ip_address
}

output "droplet_private_ip" {
  description = "Private VPC IPv4 address of the main Droplet."
  value       = module.droplet.private_ip_address
}

output "droplet_vpc_id" {
  description = "ID of the VPC attached to the main Droplet."
  value       = module.droplet.vpc_id
}

output "ssh_command" {
  description = "SSH command to connect to the main Droplet using the dedicated operator key."
  value       = "ssh -i ~/.ssh/id_exokomodo_do ${var.droplet_admin_username}@${module.droplet.public_ip_address}"
}

output "project_id" {
  description = "ID of the DigitalOcean Project containing this stack's resources."
  value       = data.digitalocean_project.this.id
}

output "vigil_server_public_ip" {
  description = "Static Reserved IPv4 address of the vigil-server Droplet."
  value       = module.vigil_server.public_ip_address
}

output "vigil_server_ssh_command" {
  description = "SSH command to connect to the vigil-server Droplet using the dedicated operator key."
  value       = "ssh -i ~/.ssh/id_exokomodo_do ${var.droplet_admin_username}@${module.vigil_server.public_ip_address}"
}
