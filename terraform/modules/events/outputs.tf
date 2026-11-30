output "test_surface" {
  value = {
    created_enabled      = oci_events_rule.order_created.is_enabled
    failed_enabled       = oci_events_rule.order_failed.is_enabled
    created_action_type  = one([for a in one(oci_events_rule.order_created.actions).actions : a.action_type])
    failed_action_type   = one([for a in one(oci_events_rule.order_failed.actions).actions : a.action_type])
    created_stream_ref   = one([for a in one(oci_events_rule.order_created.actions).actions : a.stream_id])
    failed_function_ref  = one([for a in one(oci_events_rule.order_failed.actions).actions : a.function_id])
    expected_stream_id   = var.stream_id
    expected_function_id = var.function_id
  }
}
