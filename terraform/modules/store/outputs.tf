output "database_id" {
  value = oci_database_autonomous_database.orders.id
}

output "test_surface" {
  value = {
    workload        = oci_database_autonomous_database.orders.db_workload
    mtls_required   = oci_database_autonomous_database.orders.is_mtls_connection_required
    whitelisted_ips = oci_database_autonomous_database.orders.whitelisted_ips
    private_label   = oci_database_autonomous_database.orders.private_endpoint_label
    subnet_id       = oci_database_autonomous_database.orders.subnet_id
    nsg_count       = length(oci_database_autonomous_database.orders.nsg_ids)
  }
}
