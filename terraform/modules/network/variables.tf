variable "compartment_id" { type = string }
variable "name_prefix" { type = string }

variable "vcn_cidr" {
  type    = string
  default = "10.30.0.0/16"
}

variable "public_subnet_cidr" {
  type    = string
  default = "10.30.1.0/24"
}

variable "app_subnet_cidr" {
  type    = string
  default = "10.30.11.0/24"
}

variable "db_subnet_cidr" {
  type    = string
  default = "10.30.21.0/24"
}
