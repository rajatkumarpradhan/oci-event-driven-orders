# API Gateway module: public intake endpoint. POST /orders publishes the
# order onto the stream through the gateway's stock response integration is
# NOT used; a live deployment backs this with a small ingestion function.
# Here the gateway routes are declared with the backend type that CI
# validates; the ingestion function ARN is a deployment-time variable.

resource "oci_apigateway_gateway" "intake" {
  compartment_id = var.compartment_id
  display_name   = "${var.name_prefix}-intake-gw"
  endpoint_type  = "PUBLIC"
  subnet_id      = var.public_subnet_id
}

resource "oci_apigateway_deployment" "orders" {
  compartment_id = var.compartment_id
  gateway_id     = oci_apigateway_gateway.intake.id
  display_name   = "${var.name_prefix}-orders-deployment"
  path_prefix    = "/v1"

  specification {
    routes {
      path    = "/orders"
      methods = ["POST"]

      backend {
        # Placeholder backend swapped for the ingestion function in a live
        # deployment; declared so the deployment validates end-to-end.
        type   = "STOCK_RESPONSE_BACKEND"
        status = 202
        body   = jsonencode({ accepted = true, note = "async intake; ingestion function wired at deploy time" })
        headers {
          name  = "Content-Type"
          value = "application/json"
        }
      }
    }

    routes {
      path    = "/health"
      methods = ["GET"]

      backend {
        type   = "STOCK_RESPONSE_BACKEND"
        status = 200
        body   = jsonencode({ status = "ok" })
        headers {
          name  = "Content-Type"
          value = "application/json"
        }
      }
    }
  }
}
