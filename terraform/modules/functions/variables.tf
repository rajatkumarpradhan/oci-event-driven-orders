variable "compartment_id" { type = string }
variable "name_prefix" { type = string }
variable "app_subnet_id" { type = string }

variable "image_digest" {
  description = "OCIR image reference for the order-worker function, e.g. <region>.ocir.io/<tenancy>/order-worker:1.0.0. Built and pushed by CI in a live deployment."
  type        = string
}

variable "stream_id" { type = string }
variable "db_secret_ocid" { type = string }
