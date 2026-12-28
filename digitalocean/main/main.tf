locals {
  # DigitalOcean tags are flat strings restricted to [a-zA-Z0-9:_-] (no slashes or dots).
  tags = distinct(concat(
    [
      "managed-by:terraform",
      "repo:exokomodo-iac",
      "stack:main",
    ],
    var.tags,
  ))
}

resource "digitalocean_ssh_key" "operator" {
  name       = "exokomodo-iac-operator"
  public_key = var.operator_ssh_public_key
}

# The Project already exists in the shared account, so it is looked up rather than managed here.
data "digitalocean_project" "this" {
  name = var.project_name
}

resource "digitalocean_project_resources" "this" {
  project = data.digitalocean_project.this.id
  resources = concat(
    module.droplet.project_resource_urns,
    module.vigil_server.project_resource_urns,
  )
}
