terraform {
  required_version = "~> 1.16"

  # State lives in a private, versioned DigitalOcean Space (`exokomodo-tfstate`).
  # Bootstrap via `./bootstrap/digitalocean-state.bash create` (or `gmake bootstrap`).
  backend "s3" {
    endpoints = {
      s3 = "https://nyc3.digitaloceanspaces.com"
    }
    bucket = "exokomodo-tfstate"
    key    = "digitalocean/main.tfstate"
    region = "us-east-1"

    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_s3_checksum            = true

    use_lockfile = true
  }

  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.113"
    }
    porkbun = {
      source  = "jianyuan/porkbun"
      version = "~> 0.4"
    }
  }
}
