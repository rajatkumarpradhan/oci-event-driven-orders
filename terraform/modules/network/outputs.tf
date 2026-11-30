output "public_subnet_id" {
  value = oci_core_subnet.public.id
}

output "app_subnet_id" {
  value = oci_core_subnet.app.id
}

output "db_subnet_id" {
  value = oci_core_subnet.db.id
}

output "db_nsg_id" {
  value = oci_core_network_security_group.db.id
}

output "test_surface" {
  value = {
    app_prohibits_public = oci_core_subnet.app.prohibit_public_ip_on_vnic
    db_prohibits_public  = oci_core_subnet.db.prohibit_public_ip_on_vnic
    db_ingress_source    = oci_core_network_security_group_security_rule.db_in_from_app.source
    db_ingress_port      = oci_core_network_security_group_security_rule.db_in_from_app.tcp_options[0].destination_port_range[0].min
  }
}
