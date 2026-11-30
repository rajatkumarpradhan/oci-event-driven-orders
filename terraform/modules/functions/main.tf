# Functions module: the Fn application and the order-worker function that
# consumes the orders stream and writes to the store. Runs in the private
# subnet so it can reach the database private endpoint.

resource "oci_functions_application" "orders" {
  compartment_id = var.compartment_id
  display_name   = "${var.name_prefix}-fnapp"
  subnet_ids     = [var.app_subnet_id]

  config = {
    "ORDERS_STREAM_ID"  = var.stream_id
    "DB_SECRET_OCID"    = var.db_secret_ocid
    "WORKER_BATCH_SIZE" = "20"
  }
}

resource "oci_functions_function" "order_worker" {
  application_id     = oci_functions_application.orders.id
  display_name       = "${var.name_prefix}-order-worker"
  image              = var.image_digest
  memory_in_mbs      = 256
  timeout_in_seconds = 120
}
