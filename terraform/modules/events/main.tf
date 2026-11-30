# Events module: rule that matches order intake events and fans them onto
# the stream, plus a rule that routes failed order events to the retry
# function. Failure routing lives here, not in the function code.

resource "oci_events_rule" "order_created" {
  compartment_id = var.compartment_id
  display_name   = "${var.name_prefix}-order-created"
  description    = "Route order-created events onto the orders stream."
  condition = jsonencode({
    eventType = ["com.example.orderapi.order.created.v1"]
  })

  actions {
    actions {
      action_type = "OSS"
      is_enabled  = true
      stream_id   = var.stream_id
    }
  }

  is_enabled = true
}

resource "oci_events_rule" "order_failed" {
  compartment_id = var.compartment_id
  display_name   = "${var.name_prefix}-order-failed"
  description    = "Route order-failed events to the retry function."
  condition = jsonencode({
    eventType = ["com.example.orderapi.order.failed.v1"]
  })

  actions {
    actions {
      action_type = "FAAS"
      is_enabled  = true
      function_id = var.function_id
    }
  }

  is_enabled = true
}
