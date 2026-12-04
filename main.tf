locals {
  psa_with_routes = {
    for k, v in var.private_service_access : k => v if v.import_custom_routes || v.export_custom_routes
  }
}

################################################################################
# Network
################################################################################

resource "google_compute_network" "this" {
  count = var.create ? 1 : 0

  name                            = var.name
  project                         = var.project_id
  description                     = var.description
  routing_mode                    = var.routing_mode
  mtu                             = var.mtu
  delete_default_routes_on_create = var.delete_default_routes_on_create

  # Subnets are defined explicitly so address space is always a deliberate choice
  auto_create_subnetworks = false
}

################################################################################
# Subnets
################################################################################

resource "google_compute_subnetwork" "this" {
  for_each = var.create ? var.subnets : {}

  name                     = each.key
  project                  = var.project_id
  region                   = each.value.region
  network                  = google_compute_network.this[0].id
  ip_cidr_range            = each.value.ip_cidr_range
  description              = each.value.description
  private_ip_google_access = each.value.private_ip_google_access
  purpose                  = each.value.purpose
  role                     = each.value.role

  dynamic "secondary_ip_range" {
    for_each = each.value.secondary_ranges

    content {
      range_name    = secondary_ip_range.key
      ip_cidr_range = secondary_ip_range.value
    }
  }

  dynamic "log_config" {
    for_each = each.value.flow_logs != null ? [each.value.flow_logs] : []

    content {
      aggregation_interval = log_config.value.aggregation_interval
      flow_sampling        = log_config.value.flow_sampling
      metadata             = log_config.value.metadata
    }
  }
}

################################################################################
# Firewall rules
################################################################################

resource "google_compute_firewall" "this" {
  for_each = var.create ? var.firewall_rules : {}

  name        = each.key
  project     = var.project_id
  network     = google_compute_network.this[0].id
  description = each.value.description
  direction   = each.value.direction
  priority    = each.value.priority

  source_ranges           = length(each.value.source_ranges) > 0 ? each.value.source_ranges : null
  destination_ranges      = length(each.value.destination_ranges) > 0 ? each.value.destination_ranges : null
  source_tags             = length(each.value.source_tags) > 0 ? each.value.source_tags : null
  target_tags             = length(each.value.target_tags) > 0 ? each.value.target_tags : null
  source_service_accounts = length(each.value.source_service_accounts) > 0 ? each.value.source_service_accounts : null
  target_service_accounts = length(each.value.target_service_accounts) > 0 ? each.value.target_service_accounts : null

  dynamic "allow" {
    for_each = each.value.allow

    content {
      protocol = allow.value.protocol
      ports    = length(allow.value.ports) > 0 ? allow.value.ports : null
    }
  }

  dynamic "deny" {
    for_each = each.value.deny

    content {
      protocol = deny.value.protocol
      ports    = length(deny.value.ports) > 0 ? deny.value.ports : null
    }
  }

  dynamic "log_config" {
    for_each = each.value.log_metadata != null ? [each.value.log_metadata] : []

    content {
      metadata = log_config.value
    }
  }
}

################################################################################
# Cloud NAT
################################################################################

resource "google_compute_router" "this" {
  for_each = var.create ? var.cloud_nat : {}

  name    = "${var.name}-${each.key}"
  project = var.project_id
  region  = each.value.region
  network = google_compute_network.this[0].id
}

resource "google_compute_router_nat" "this" {
  for_each = var.create ? var.cloud_nat : {}

  name                               = "${var.name}-${each.key}"
  project                            = var.project_id
  region                             = each.value.region
  router                             = google_compute_router.this[each.key].name
  nat_ip_allocate_option             = each.value.nat_ip_allocate_option
  nat_ips                            = length(each.value.nat_ips) > 0 ? each.value.nat_ips : null
  source_subnetwork_ip_ranges_to_nat = each.value.source_subnetwork_ip_ranges_to_nat
  min_ports_per_vm                   = each.value.min_ports_per_vm

  log_config {
    enable = true
    filter = each.value.log_filter
  }

  lifecycle {
    precondition {
      condition     = each.value.nat_ip_allocate_option != "MANUAL_ONLY" || length(each.value.nat_ips) > 0
      error_message = "nat_ip_allocate_option MANUAL_ONLY needs at least one address in nat_ips."
    }

    precondition {
      condition     = each.value.nat_ip_allocate_option != "AUTO_ONLY" || length(each.value.nat_ips) == 0
      error_message = "nat_ips only applies with MANUAL_ONLY. Remove it or change nat_ip_allocate_option."
    }
  }
}

################################################################################
# Private services access
################################################################################

resource "google_compute_global_address" "psa" {
  for_each = var.create ? var.private_service_access : {}

  name          = "${var.name}-${each.key}"
  project       = var.project_id
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = each.value.prefix_length
  address       = each.value.address
  network       = google_compute_network.this[0].id
}

resource "google_service_networking_connection" "psa" {
  for_each = var.create ? var.private_service_access : {}

  network                 = google_compute_network.this[0].id
  service                 = each.value.service
  reserved_peering_ranges = [google_compute_global_address.psa[each.key].name]
}

resource "google_compute_network_peering_routes_config" "psa" {
  for_each = var.create ? local.psa_with_routes : {}

  project = var.project_id
  peering = google_service_networking_connection.psa[each.key].peering
  network = google_compute_network.this[0].name

  import_custom_routes = each.value.import_custom_routes
  export_custom_routes = each.value.export_custom_routes
}
