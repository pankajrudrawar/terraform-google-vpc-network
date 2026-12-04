output "network_id" {
  description = "ID of the VPC network, in the form `projects/P/global/networks/N`"
  value       = try(google_compute_network.this[0].id, null)
}

output "network_name" {
  description = "Name of the VPC network"
  value       = try(google_compute_network.this[0].name, null)
}

output "network_self_link" {
  description = "Self link of the VPC network"
  value       = try(google_compute_network.this[0].self_link, null)
}

output "subnet_ids" {
  description = "Map of subnet IDs keyed by subnet name"
  value       = { for k, v in google_compute_subnetwork.this : k => v.id }
}

output "subnet_self_links" {
  description = "Map of subnet self links keyed by subnet name"
  value       = { for k, v in google_compute_subnetwork.this : k => v.self_link }
}

output "subnet_cidr_blocks" {
  description = "Map of subnet primary CIDR blocks keyed by subnet name"
  value       = { for k, v in google_compute_subnetwork.this : k => v.ip_cidr_range }
}

output "firewall_rule_names" {
  description = "Names of the firewall rules"
  value       = [for v in google_compute_firewall.this : v.name]
}

output "cloud_nat_names" {
  description = "Map of Cloud NAT gateway names keyed by the cloud_nat key"
  value       = { for k, v in google_compute_router_nat.this : k => v.name }
}

output "private_service_access_ranges" {
  description = "Map of reserved private services access range names keyed by connection name"
  value       = { for k, v in google_compute_global_address.psa : k => v.name }
}

output "private_service_access_peerings" {
  description = "Map of VPC peering names created for private services access, keyed by connection name"
  value       = { for k, v in google_service_networking_connection.psa : k => v.peering }
}
