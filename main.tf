terraform {
  required_providers {
    oci = {
      source = "oracle/oci"
    }
  }
}

# Providers
provider "oci" {
  alias  = "primary"
  region = var.primary_region
}

provider "oci" {
  alias  = "dr"
  region = var.dr_region
}

# Random suffix for unique resource names
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# Object Storage for DR logs
data "oci_objectstorage_namespace" "ns" {
  compartment_id = var.compartment_ocid
}

resource "oci_objectstorage_bucket" "dr_logs_primary" {
  provider       = oci.primary
  compartment_id = var.compartment_ocid
  name           = "healthcare-dr-logs-${random_string.suffix.result}"
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  versioning     = "Enabled"
}

resource "oci_objectstorage_bucket" "dr_logs_dr" {
  provider       = oci.dr
  compartment_id = var.compartment_ocid
  name           = "healthcare-dr-logs-${random_string.suffix.result}"
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  versioning     = "Enabled"
}

# Regional Infrastructure
module "primary_infrastructure" {
  source = "./modules/healthcare-region"
  
  providers = {
    oci = oci.primary
  }
  
  compartment_ocid    = var.compartment_ocid
  region              = var.primary_region
  instance_shape      = var.instance_shape
  instance_ocpus      = var.instance_ocpus
  instance_memory_gb  = var.instance_memory_gb
  ssh_public_key_path = var.ssh_public_key_path
  environment_suffix  = "primary"
}

module "dr_infrastructure" {
  source = "./modules/healthcare-region"
  count  = var.enable_dr ? 1 : 0
  
  providers = {
    oci = oci.dr
  }
  
  compartment_ocid    = var.compartment_ocid
  region              = var.dr_region
  instance_shape      = var.instance_shape
  instance_ocpus      = var.instance_ocpus
  instance_memory_gb  = var.instance_memory_gb
  ssh_public_key_path = var.ssh_public_key_path
  environment_suffix  = "dr"
}

# OCI Full Stack Disaster Recovery Protection Groups
resource "oci_disaster_recovery_dr_protection_group" "primary" {
  provider       = oci.primary
  compartment_id = var.compartment_ocid
  display_name   = "healthcare-primary-pg"
  
  log_location {
    bucket    = oci_objectstorage_bucket.dr_logs_primary.name
    namespace = data.oci_objectstorage_namespace.ns.namespace
  }
}

resource "oci_disaster_recovery_dr_protection_group" "dr" {
  count          = var.enable_dr ? 1 : 0
  provider       = oci.dr
  compartment_id = var.compartment_ocid
  display_name   = "healthcare-dr-pg"
  
  log_location {
    bucket    = oci_objectstorage_bucket.dr_logs_dr.name
    namespace = data.oci_objectstorage_namespace.ns.namespace
  }
  
  association {
    role        = "STANDBY"
    peer_id     = oci_disaster_recovery_dr_protection_group.primary.id
    peer_region = var.primary_region
  }
  
  lifecycle {
    create_before_destroy = false
  }
  
  depends_on = [oci_disaster_recovery_dr_protection_group.primary]
}

# DNS Zone (optional - create only if dns_zone_name is provided)
resource "oci_dns_zone" "healthcare" {
  count          = var.dns_zone_name != "" ? 1 : 0
  provider       = oci.primary
  compartment_id = var.compartment_ocid
  name           = var.dns_zone_name
  zone_type      = "PRIMARY"
}

# DNS A Records for Primary Region
resource "oci_dns_rrset" "primary" {
  count           = var.dns_zone_name != "" ? 1 : 0
  provider        = oci.primary
  zone_name_or_id = oci_dns_zone.healthcare[0].name
  domain          = "${var.primary_subdomain}.${var.dns_zone_name}"
  rtype           = "A"
  
  items {
    domain = "${var.primary_subdomain}.${var.dns_zone_name}"
    rtype  = "A"
    rdata  = module.primary_infrastructure.vm_public_ip
    ttl    = 300
  }
}

# DNS A Records for DR Region
resource "oci_dns_rrset" "dr" {
  count           = var.dns_zone_name != "" && var.enable_dr ? 1 : 0
  provider        = oci.primary  # DNS records are managed from primary region
  zone_name_or_id = oci_dns_zone.healthcare[0].name
  domain          = "${var.dr_subdomain}.${var.dns_zone_name}"
  rtype           = "A"
  
  items {
    domain = "${var.dr_subdomain}.${var.dns_zone_name}"
    rtype  = "A"
    rdata  = module.dr_infrastructure[0].vm_public_ip
    ttl    = 300
  }
}

# Main application DNS record (points to primary by default)
resource "oci_dns_rrset" "main" {
  count           = var.dns_zone_name != "" ? 1 : 0
  provider        = oci.primary
  zone_name_or_id = oci_dns_zone.healthcare[0].name
  domain          = var.dns_zone_name
  rtype           = "A"
  
  items {
    domain = var.dns_zone_name
    rtype  = "A"
    rdata  = module.primary_infrastructure.vm_public_ip
    ttl    = 300
  }
}