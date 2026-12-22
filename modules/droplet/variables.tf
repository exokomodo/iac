variable "name" {
  description = "Name prefix for the Droplet, VPC, and Cloud Firewall."
  type        = string
}

variable "region" {
  description = "DigitalOcean region slug for the VPC, Droplet, and Reserved IP."
  type        = string
  default     = "nyc3"
}

variable "vpc_ip_range" {
  description = "RFC1918 CIDR range for the Droplet's dedicated VPC."
  type        = string
  default     = "10.200.0.0/20"
}

variable "droplet_size" {
  description = "DigitalOcean Droplet size slug."
  type        = string
  default     = "s-1vcpu-2gb"
}

variable "image" {
  description = "DigitalOcean OS image slug for the Droplet."
  type        = string
  default     = "ubuntu-24-04-x64"
}

variable "admin_username" {
  description = "Non-root sudo username created by cloud-init with the authorized SSH keys."
  type        = string
  default     = "exokomodo"
}

variable "ssh_key_fingerprints" {
  description = "DigitalOcean SSH key IDs or fingerprints authorized on the Droplet."
  type        = list(string)
}

variable "allowed_ssh_cidrs" {
  description = "Source CIDR blocks permitted to reach TCP port 22."
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}

variable "extra_inbound_rules" {
  description = "Additional inbound Cloud Firewall rules beyond SSH."
  type = list(object({
    protocol         = string
    port_range       = string
    source_addresses = list(string)
  }))
  default = []
}

variable "tags" {
  description = "DigitalOcean tags applied to resources that support tagging (no slashes or dots)."
  type        = list(string)
  default     = []
}
