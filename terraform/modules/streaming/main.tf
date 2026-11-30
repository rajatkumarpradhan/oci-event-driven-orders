# Streaming module: one OCI Stream carrying the order-events topic and a
# stream pool to hold it. Events and Functions consume from here.

resource "oci_streaming_stream_pool" "this" {
  compartment_id = var.compartment_id
  name           = "${var.name_prefix}-pool"
}

resource "oci_streaming_stream" "orders" {
  name               = "${var.name_prefix}-orders"
  partitions         = var.partitions
  stream_pool_id     = oci_streaming_stream_pool.this.id
  retention_in_hours = var.retention_hours
}
