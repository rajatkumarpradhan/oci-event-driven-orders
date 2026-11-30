variable "compartment_id" { type = string }
variable "name_prefix" { type = string }
variable "db_subnet_id" { type = string }
variable "db_nsg_id" { type = string }

variable "db_admin_password" {
  type      = string
  sensitive = true
}
