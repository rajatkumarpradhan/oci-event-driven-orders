variable "compartment_id" { type = string }
variable "name_prefix" { type = string }

variable "partitions" {
  description = "Stream partitions. 1 is the minimum and cheapest."
  type        = number
  default     = 1
}

variable "retention_hours" {
  type    = number
  default = 24
}
