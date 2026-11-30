output "intake_endpoint" {
  value = module.api_gateway.deployment_endpoint
}

output "orders_stream_id" {
  value = module.streaming.stream_id
}

output "worker_function_id" {
  value = module.functions.function_id
}

output "orders_database_id" {
  value = module.store.database_id
}
