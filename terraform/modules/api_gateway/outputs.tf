output "gateway_id" {
  value = oci_apigateway_gateway.intake.id
}

output "deployment_endpoint" {
  value = "${oci_apigateway_gateway.intake.hostname}${oci_apigateway_deployment.orders.path_prefix}"
}

output "test_surface" {
  value = {
    endpoint_type = oci_apigateway_gateway.intake.endpoint_type
    path_prefix   = oci_apigateway_deployment.orders.path_prefix
    route_count   = length(oci_apigateway_deployment.orders.specification[0].routes)
    order_methods = oci_apigateway_deployment.orders.specification[0].routes[0].methods
    subnet_id     = oci_apigateway_gateway.intake.subnet_id
  }
}
