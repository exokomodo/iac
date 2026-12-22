# Authentication comes from environment variables (loaded from .env by the Makefile):
#   DIGITALOCEAN_TOKEN
#   SPACES_ACCESS_KEY_ID
#   SPACES_SECRET_ACCESS_KEY
#   PORKBUN_API_KEY
#   PORKBUN_SECRET_KEY
#
# Spaces keys authenticate Terraform's S3 remote state backend pointing at the private
# exokomodo-tfstate Space. The Makefile maps SPACES_* to AWS_* automatically.
provider "digitalocean" {}

provider "porkbun" {}
