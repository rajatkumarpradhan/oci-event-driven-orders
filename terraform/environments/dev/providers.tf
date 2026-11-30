# Standard OCI provider chain (API key, instance principal, Resource
# Manager). No credentials live in this repo.
provider "oci" {
  region = var.region
}
