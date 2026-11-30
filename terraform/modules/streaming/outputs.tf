output "stream_id" {
  value = oci_streaming_stream.orders.id
}

output "test_surface" {
  value = {
    partitions      = oci_streaming_stream.orders.partitions
    retention_hours = oci_streaming_stream.orders.retention_in_hours
    stream_pool_ref = oci_streaming_stream.orders.stream_pool_id
    pool_id         = oci_streaming_stream_pool.this.id
  }
}
