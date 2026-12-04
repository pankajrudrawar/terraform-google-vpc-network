variable "create" {
  description = "Controls whether any resources are created by this module"
  type        = bool
  default     = true
}

variable "name" {
  description = "Name of the VPC network. Also prefixes routers, NAT gateways and reserved ranges"
  type        = string
}

variable "project_id" {
  description = "Project that owns the network. Uses the provider project when null"
  type        = string
  default     = null
}

variable "description" {
  description = "Description of the network"
  type        = string
  default     = null
}

variable "routing_mode" {
  description = "REGIONAL or GLOBAL dynamic routing"
  type        = string
  default     = "REGIONAL"

  validation {
    condition     = contains(["REGIONAL", "GLOBAL"], var.routing_mode)
    error_message = "routing_mode must be REGIONAL or GLOBAL."
  }
}

variable "mtu" {
  description = "Maximum transmission unit, 1300 to 8896. Uses the service default of 1460 when null"
  type        = number
  default     = null
}

variable "delete_default_routes_on_create" {
  description = "Delete the default 0.0.0.0/0 internet route when the network is created"
  type        = bool
  default     = false
}

variable "subnets" {
  description = "Map of subnets keyed by subnet name. `secondary_ranges` maps a range name to a CIDR block, for GKE pods and services. `flow_logs` turns on VPC Flow Logs"
  type = map(object({
    region                   = string
    ip_cidr_range            = string
    description              = optional(string)
    private_ip_google_access = optional(bool, true)
    purpose                  = optional(string)
    role                     = optional(string)
    secondary_ranges         = optional(map(string), {})
    flow_logs = optional(object({
      aggregation_interval = optional(string, "INTERVAL_5_SEC")
      flow_sampling        = optional(number, 0.5)
      metadata             = optional(string, "INCLUDE_ALL_METADATA")
    }))
  }))
  default = {}
}

variable "firewall_rules" {
  description = "Map of firewall rules keyed by rule name. Give an INGRESS rule `source_ranges`, `source_tags` or `source_service_accounts`. Set `log_metadata` to INCLUDE_ALL_METADATA or EXCLUDE_ALL_METADATA to turn on logging"
  type = map(object({
    description             = optional(string)
    direction               = optional(string, "INGRESS")
    priority                = optional(number, 1000)
    source_ranges           = optional(list(string), [])
    destination_ranges      = optional(list(string), [])
    source_tags             = optional(list(string), [])
    target_tags             = optional(list(string), [])
    source_service_accounts = optional(list(string), [])
    target_service_accounts = optional(list(string), [])
    log_metadata            = optional(string)

    allow = optional(list(object({
      protocol = string
      ports    = optional(list(string), [])
    })), [])

    deny = optional(list(object({
      protocol = string
      ports    = optional(list(string), [])
    })), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for r in values(var.firewall_rules) : contains(["INGRESS", "EGRESS"], r.direction)])
    error_message = "Each firewall rule direction must be INGRESS or EGRESS."
  }

  validation {
    condition     = alltrue([for r in values(var.firewall_rules) : length(r.allow) + length(r.deny) > 0])
    error_message = "Each firewall rule needs at least one allow or deny entry."
  }
}

variable "cloud_nat" {
  description = "Map of Cloud NAT gateways keyed by name. Each one gets its own Cloud Router in `region`. Use `nat_ips` with MANUAL_ONLY"
  type = map(object({
    region                             = string
    nat_ip_allocate_option             = optional(string, "AUTO_ONLY")
    nat_ips                            = optional(list(string), [])
    source_subnetwork_ip_ranges_to_nat = optional(string, "ALL_SUBNETWORKS_ALL_IP_RANGES")
    min_ports_per_vm                   = optional(number)
    log_filter                         = optional(string, "ERRORS_ONLY")
  }))
  default = {}
}

variable "private_service_access" {
  description = "Map of private services access connections keyed by name. `service` is the producer, for example `servicenetworking.googleapis.com` for Cloud SQL and Filestore or `netapp.servicenetworking.goog` for NetApp Volumes"
  type = map(object({
    service              = string
    prefix_length        = optional(number, 24)
    address              = optional(string)
    import_custom_routes = optional(bool, false)
    export_custom_routes = optional(bool, false)
  }))
  default = {}
}
