variable "region" {
  description = "Default DigitalOcean region slug for all resources."
  type        = string
  default     = "nyc3"
}

variable "project_name" {
  description = "Name of the existing DigitalOcean Project grouping this stack's resources."
  type        = string
  default     = "exokomodo"
}

variable "tags" {
  description = "Extra DigitalOcean tags appended to the defaults in main.tf (only letters, digits, colons, hyphens, and underscores)."
  type        = list(string)
  default     = []
}

variable "operator_ssh_public_key" {
  description = "SSH public key registered with DigitalOcean and injected into the Droplet. Public half only."
  type        = string
  default     = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICP+YuxJdVIEmlydEa6cfYlR3mN0MipZQTTvFNOsbaIs exokomodo@digitalocean"
}

variable "droplet_name" {
  description = "Hostname and resource prefix for the main Droplet."
  type        = string
  default     = "vigil"
}

# This DigitalOcean account is shared with another IaC repository whose VPC uses the module
# default, 10.200.0.0/20. DigitalOcean rejects overlapping VPC ranges within an account, so this
# stack must use a different range.
variable "vpc_ip_range" {
  description = "RFC1918 CIDR range for the Droplet's dedicated VPC."
  type        = string
  default     = "10.201.0.0/20"
}

variable "droplet_size" {
  description = "DigitalOcean Droplet size slug."
  type        = string
  default     = "s-1vcpu-2gb"
}

variable "droplet_admin_username" {
  description = "Non-root sudo username provisioned by cloud-init on the Droplet."
  type        = string
  default     = "exokomodo"
}

variable "allowed_ssh_cidrs" {
  description = "Source CIDR blocks permitted to reach TCP port 22 on the Droplet."
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}

variable "vigil_server_name" {
  description = "Hostname and resource prefix for the Droplet that runs vigil-server."
  type        = string
  default     = "vigil-trial"
}

# Must not overlap with var.vpc_ip_range or with a VPC of the other repository in this account.
variable "vigil_server_vpc_ip_range" {
  description = "RFC1918 CIDR range for the dedicated VPC of the vigil-server Droplet."
  type        = string
  default     = "10.203.0.0/20"
}

# vigil-server was measured at about 110 MB. It is installed from a package, not built on the Droplet.
variable "vigil_server_droplet_size" {
  description = "DigitalOcean Droplet size slug for vigil-server."
  type        = string
  default     = "s-1vcpu-1gb"
}

variable "vigil_server_setup_ssh_public_key" {
  description = "SSH public key for setting up vigil-server. It opens the vigil-server Droplet only. Public half only."
  type        = string
  default     = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBXeft5iLfcLB0mDHYDan3YkNNk+ZEGq9kHVZWcXXrwW vigil-trial-setup"
}
