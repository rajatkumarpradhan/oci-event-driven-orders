output "function_id" {
  value = oci_functions_function.order_worker.id
}

output "application_id" {
  value = oci_functions_application.orders.id
}

output "test_surface" {
  value = {
    memory_mb        = oci_functions_function.order_worker.memory_in_mbs
    timeout_seconds  = oci_functions_function.order_worker.timeout_in_seconds
    app_config_keys  = sort(keys(oci_functions_application.orders.config))
    app_subnet_count = length(oci_functions_application.orders.subnet_ids)
    subnet_ids       = oci_functions_application.orders.subnet_ids
  }
}
