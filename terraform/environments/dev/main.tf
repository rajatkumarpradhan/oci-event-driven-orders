# Composition root: intake (API gateway) -> stream -> worker function ->
# store (AJD). Failure events route to the retry function via Events.

locals {
  name_prefix = "edorders-dev"
}

module "network" {
  source = "../../modules/network"

  compartment_id = var.compartment_ocid
  name_prefix    = local.name_prefix
}

module "streaming" {
  source = "../../modules/streaming"

  compartment_id = var.compartment_ocid
  name_prefix    = local.name_prefix
}

module "store" {
  source = "../../modules/store"

  compartment_id    = var.compartment_ocid
  db_subnet_id      = module.network.db_subnet_id
  db_nsg_id         = module.network.db_nsg_id
  name_prefix       = local.name_prefix
  db_admin_password = var.db_admin_password
}

module "functions" {
  source = "../../modules/functions"

  compartment_id = var.compartment_ocid
  name_prefix    = local.name_prefix
  app_subnet_id  = module.network.app_subnet_id
  image_digest   = var.image_digest
  stream_id      = module.streaming.stream_id
  db_secret_ocid = var.db_secret_ocid
}

module "events" {
  source = "../../modules/events"

  compartment_id = var.compartment_ocid
  name_prefix    = local.name_prefix
  stream_id      = module.streaming.stream_id
  function_id    = module.functions.function_id
}

module "api_gateway" {
  source = "../../modules/api_gateway"

  compartment_id   = var.compartment_ocid
  name_prefix      = local.name_prefix
  public_subnet_id = module.network.public_subnet_id
  stream_id        = module.streaming.stream_id
}
