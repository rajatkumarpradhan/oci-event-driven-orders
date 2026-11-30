# Store module: Autonomous JSON Database holding processed orders, private
# endpoint only. Chosen over ATP here because orders are document-shaped;
# the same module pattern as the enterprise flagship applies.

resource "oci_database_autonomous_database" "orders" {
  compartment_id = var.compartment_id
  db_name        = "ordersdb"
  display_name   = "${var.name_prefix}-orders-db"
  admin_password = var.db_admin_password

  db_workload              = "AJD"
  is_free_tier             = true
  cpu_core_count           = 1
  data_storage_size_in_tbs = 1
  db_version               = "19c"
  license_model            = "LICENSE_INCLUDED"

  subnet_id                   = var.db_subnet_id
  nsg_ids                     = [var.db_nsg_id]
  private_endpoint_label      = "orders"
  is_mtls_connection_required = true
}
