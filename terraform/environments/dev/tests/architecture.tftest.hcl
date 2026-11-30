# Architecture tests. The OCI provider is MOCKED: no tenancy, no credentials,
# no live resources. Plan runs verify literal settings; an apply run against
# the mock verifies cross-resource wiring.

mock_provider "oci" {
  override_data {
    target = module.network.data.oci_core_services.all
    values = {
      services = [{
        id         = "ocid1.service.oc1..mock"
        cidr_block = "all-mock-services-in-oracle-services-network"
        name       = "All Mock Services In Oracle Services Network"
      }]
    }
  }
}

variables {
  region            = "ap-hyderabad-1"
  compartment_ocid  = "ocid1.compartment.oc1..test"
  db_admin_password = "test-password-not-real-123"
  db_secret_ocid    = "ocid1.vaultsecret.oc1..test"
  image_digest      = "hyd.ocir.io/example/order-worker:1.0.0"
}

run "private_tiers_have_no_public_ips" {
  command = plan

  assert {
    condition     = module.network.test_surface.app_prohibits_public == true
    error_message = "Function subnet must prohibit public IPs."
  }

  assert {
    condition     = module.network.test_surface.db_prohibits_public == true
    error_message = "Database subnet must prohibit public IPs."
  }

  assert {
    condition     = module.network.test_surface.db_ingress_port == 1522
    error_message = "DB ingress must be SQL*Net (1522) only."
  }
}

run "store_is_private_json_db" {
  command = plan

  assert {
    condition     = module.store.test_surface.workload == "AJD"
    error_message = "Store must be an Autonomous JSON Database."
  }

  assert {
    condition     = module.store.test_surface.mtls_required == true
    error_message = "Store must require mTLS wallet connections."
  }

  assert {
    condition     = module.store.test_surface.whitelisted_ips == null
    error_message = "Store must not whitelist public IPs."
  }

  assert {
    condition     = module.store.test_surface.private_label == "orders"
    error_message = "Store must use the private endpoint label."
  }

  assert {
    condition     = module.store.test_surface.nsg_count == 1
    error_message = "Store must sit behind exactly the database NSG."
  }
}

run "stream_settings" {
  command = plan

  assert {
    condition     = module.streaming.test_surface.partitions == 1
    error_message = "Stream must use the minimum partition count."
  }

  assert {
    condition     = module.streaming.test_surface.retention_hours >= 24
    error_message = "Stream retention must be at least 24 hours."
  }
}

run "events_route_created_to_stream_and_failed_to_function" {
  command = plan

  assert {
    condition     = module.events.test_surface.created_action_type == "OSS"
    error_message = "order-created rule must target the stream (OSS)."
  }

  assert {
    condition     = module.events.test_surface.failed_action_type == "FAAS"
    error_message = "order-failed rule must target the retry function (FAAS)."
  }

  assert {
    condition     = module.events.test_surface.created_enabled && module.events.test_surface.failed_enabled
    error_message = "Both event rules must be enabled."
  }
}

run "function_is_private_and_bounded" {
  command = plan

  assert {
    condition     = module.functions.test_surface.memory_mb <= 512
    error_message = "Function memory must stay small (cost control)."
  }

  assert {
    condition     = module.functions.test_surface.timeout_seconds <= 300
    error_message = "Function timeout must be bounded."
  }

  assert {
    condition     = module.functions.test_surface.app_subnet_count == 1
    error_message = "Function app must attach exactly one private subnet."
  }

  assert {
    condition     = contains(module.functions.test_surface.app_config_keys, "ORDERS_STREAM_ID")
    error_message = "Function app config must carry the stream id."
  }
}

run "gateway_is_public_with_health_route" {
  command = plan

  assert {
    condition     = module.api_gateway.test_surface.endpoint_type == "PUBLIC"
    error_message = "Intake gateway must be public."
  }

  assert {
    condition     = module.api_gateway.test_surface.route_count == 2
    error_message = "Deployment must expose /orders and /health."
  }

  assert {
    condition     = module.api_gateway.test_surface.order_methods == tolist(["POST"])
    error_message = "Order intake must accept POST only."
  }
}

# Apply against the mock makes computed IDs known so wiring can be asserted.
run "wiring_apply" {
  command = apply

  assert {
    condition     = module.events.test_surface.created_stream_ref == module.events.test_surface.expected_stream_id
    error_message = "order-created rule must publish onto the orders stream."
  }

  assert {
    condition     = module.events.test_surface.failed_function_ref == module.events.test_surface.expected_function_id
    error_message = "order-failed rule must invoke the worker function."
  }

  assert {
    condition     = module.store.test_surface.subnet_id == module.network.db_subnet_id
    error_message = "Store must be placed in the database subnet."
  }

  assert {
    condition     = module.streaming.test_surface.stream_pool_ref == module.streaming.test_surface.pool_id
    error_message = "Stream must live in the stack's stream pool."
  }
}
