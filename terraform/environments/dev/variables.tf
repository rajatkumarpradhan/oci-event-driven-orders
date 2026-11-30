variable "region" { type = string }
variable "compartment_ocid" { type = string }

variable "db_admin_password" {
  type      = string
  sensitive = true
}

variable "db_secret_ocid" {
  description = "Vault secret OCID holding the DB wallet password the worker reads."
  type        = string
}

variable "image_digest" {
  description = "OCIR reference for the order-worker function image."
  type        = string
}
