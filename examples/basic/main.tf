terraform {
  required_version = ">= 1.5.7"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

variable "project_id" {
  description = "Project that owns the network"
  type        = string
}

variable "region" {
  description = "Region for the subnet and Cloud NAT"
  type        = string
  default     = "us-central1"
}

resource "google_project_service" "apis" {
  for_each = toset(["compute.googleapis.com", "servicenetworking.googleapis.com"])

  project            = var.project_id
  service            = each.key
  disable_on_destroy = false
}

module "vpc_network" {
  source = "../.."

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

output "subnet_ids" {
  value = module.vpc_network.subnet_ids
}
