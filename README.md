# terraform-google-vpc-network

Terraform module for a Google Cloud VPC network: custom subnets with secondary ranges and flow logs, firewall rules, Cloud NAT and private services access for managed storage.

[![Validate](https://github.com/pankajrudrawar/terraform-google-vpc-network/actions/workflows/validate.yml/badge.svg)](https://github.com/pankajrudrawar/terraform-google-vpc-network/actions/workflows/validate.yml)
[![Terraform Registry](https://img.shields.io/badge/registry-pankajrudrawar%2Fvpc--network%2Fgoogle-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/modules/pankajrudrawar/vpc-network/google)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
![Terraform](https://img.shields.io/badge/terraform-%E2%89%A5%201.5.7-7B42BC?logo=terraform&logoColor=white)
![Google Cloud](https://img.shields.io/badge/Google_Cloud-module-4285F4)

## Features

- Custom-mode network, so every subnet is a deliberate choice
- Subnets as a map, with secondary ranges for GKE and optional VPC Flow Logs
- Firewall rules as a map with allow and deny entries, tags and service accounts, and optional logging
- Cloud NAT gateways, each with its own Cloud Router, using automatic or manual addresses
- Private services access for Filestore, NetApp Volumes, Cloud SQL and other managed services, with optional custom route exchange
- Plan-time checks for NAT address settings

## Usage

```hcl
module "vpc_network" {
  source  = "pankajrudrawar/vpc-network/google"
  version = "~> 0.1"

  name       = "vpc-example"
  project_id = var.project_id

  subnets = {
    app = {
      region        = var.region
      ip_cidr_range = "10.30.1.0/24"

      secondary_ranges = {
        pods     = "10.31.0.0/17"
        services = "10.31.128.0/22"
      }

      flow_logs = {}
    }
  }

  firewall_rules = {
    allow-https-from-iap = {
      description   = "Allow HTTPS from Identity-Aware Proxy ranges"
      source_ranges = ["35.235.240.0/20"]
      allow = [
        {
          protocol = "tcp"
          ports    = ["443"]
        }
      ]
    }
  }

  cloud_nat = {
    main = {
      region = var.region
    }
  }

  # Lets NetApp Volumes and Filestore reach this network
  private_service_access = {
    netapp = {
      service              = "netapp.servicenetworking.goog"
      import_custom_routes = true
      export_custom_routes = true
    }
  }

  depends_on = [google_project_service.apis]
}
```

A complete, runnable configuration is in [`examples/basic`](examples/basic).

## Notes

- Private services access ranges are allocated per connection. `netapp.servicenetworking.goog` serves NetApp Volumes and `servicenetworking.googleapis.com` serves Filestore (when using private services access) and Cloud SQL.
- Peering route exchange (`import_custom_routes` and `export_custom_routes`) is off by default. NetApp Volumes expects both on.
- The Compute Engine and Service Networking APIs must be enabled in the project. The example enables them.

## Module reference

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.5.7 |
| google | >= 6.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| create | Controls whether any resources are created by this module | `bool` | `true` | no |
| name | Name of the VPC network. Also prefixes routers, NAT gateways and reserved ranges | `string` | n/a | yes |
| project_id | Project that owns the network. Uses the provider project when null | `string` | `null` | no |
| description | Description of the network | `string` | `null` | no |
| routing_mode | REGIONAL or GLOBAL dynamic routing | `string` | `"REGIONAL"` | no |
| mtu | Maximum transmission unit, 1300 to 8896. Uses the service default of 1460 when null | `number` | `null` | no |
| delete_default_routes_on_create | Delete the default 0.0.0.0/0 internet route when the network is created | `bool` | `false` | no |
| subnets | Map of subnets keyed by subnet name. `secondary_ranges` maps a range name to a CIDR block, for GKE pods and services. `flow_logs` turns on VPC Flow Logs | `map(object)` | `{}` | no |
| firewall_rules | Map of firewall rules keyed by rule name. Give an INGRESS rule `source_ranges`, `source_tags` or `source_service_accounts`. Set `log_metadata` to INCLUDE_ALL_METADATA or EXCLUDE_ALL_METADATA to turn on logging | `map(object)` | `{}` | no |
| cloud_nat | Map of Cloud NAT gateways keyed by name. Each one gets its own Cloud Router in `region`. Use `nat_ips` with MANUAL_ONLY | `map(object)` | `{}` | no |
| private_service_access | Map of private services access connections keyed by name. `service` is the producer, for example `servicenetworking.googleapis.com` for Cloud SQL and Filestore or `netapp.servicenetworking.goog` for NetApp Volumes | `map(object)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| network_id | ID of the VPC network, in the form `projects/P/global/networks/N` |
| network_name | Name of the VPC network |
| network_self_link | Self link of the VPC network |
| subnet_ids | Map of subnet IDs keyed by subnet name |
| subnet_self_links | Map of subnet self links keyed by subnet name |
| subnet_cidr_blocks | Map of subnet primary CIDR blocks keyed by subnet name |
| firewall_rule_names | Names of the firewall rules |
| cloud_nat_names | Map of Cloud NAT gateway names keyed by the cloud_nat key |
| private_service_access_ranges | Map of reserved private services access range names keyed by connection name |
| private_service_access_peerings | Map of VPC peering names created for private services access, keyed by connection name |
<!-- END_TF_DOCS -->

## Contributing

Issues and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first, and ask questions in [Discussions](https://github.com/pankajrudrawar/terraform-google-vpc-network/discussions). Run `pre-commit run -a` before opening a pull request. It formats the code, validates it, runs TFLint and refreshes the reference tables above with terraform-docs.

Security problems should be reported privately. See [SECURITY.md](SECURITY.md).

## License

Apache 2.0. See [LICENSE](LICENSE).
