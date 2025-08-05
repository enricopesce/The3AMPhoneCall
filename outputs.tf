# DNS Configuration Outputs
output "dns_zone_name" {
  description = "DNS zone name (if configured)"
  value       = var.dns_zone_name != "" ? var.dns_zone_name : "Not configured"
}

output "dns_zone_nameservers" {
  description = "DNS zone nameservers (if zone was created by Terraform)"
  value       = var.dns_zone_name != "" ? oci_dns_zone.healthcare[0].nameservers : []
}

# Primary Region Outputs
output "primary_url" {
  description = "Primary application URL"
  value       = var.dns_zone_name != "" ? "http://${var.primary_subdomain}.${var.dns_zone_name}:5000" : module.primary_infrastructure.application_url
}

output "primary_ip" {
  description = "Primary application IP (for reference)"
  value       = module.primary_infrastructure.vm_public_ip
}

output "primary_ssh" {
  description = "SSH command for primary region"
  value       = var.dns_zone_name != "" ? "ssh opc@${var.primary_subdomain}.${var.dns_zone_name}" : module.primary_infrastructure.ssh_command
}

# DR Region Outputs
output "dr_url" {
  description = "DR application URL"
  value = var.enable_dr ? (
    var.dns_zone_name != "" ? "http://${var.dr_subdomain}.${var.dns_zone_name}:5000" : module.dr_infrastructure[0].application_url
  ) : "DR not enabled"
}

output "dr_ip" {
  description = "DR application IP (for reference)"
  value       = var.enable_dr ? module.dr_infrastructure[0].vm_public_ip : "DR not enabled"
}

output "dr_ssh" {
  description = "SSH command for DR region"
  value = var.enable_dr ? (
    var.dns_zone_name != "" ? "ssh opc@${var.dr_subdomain}.${var.dns_zone_name}" : module.dr_infrastructure[0].ssh_command
  ) : "DR not enabled"
}

# Main Application URL (points to primary)
output "main_url" {
  description = "Main application URL (points to primary)"
  value       = var.dns_zone_name != "" ? "http://${var.dns_zone_name}:5000" : module.primary_infrastructure.application_url
}

# Full Stack DR Summary
output "fsdr_summary" {
  description = "Full Stack Disaster Recovery summary"
  value = {
    service = "OCI Full Stack Disaster Recovery"
    dns = {
      enabled   = var.dns_zone_name != ""
      zone_name = var.dns_zone_name
      main_url  = var.dns_zone_name != "" ? "http://${var.dns_zone_name}:5000" : "DNS not configured"
    }
    primary = {
      region   = var.primary_region
      url      = var.dns_zone_name != "" ? "http://${var.primary_subdomain}.${var.dns_zone_name}:5000" : module.primary_infrastructure.application_url
      dns_name = var.dns_zone_name != "" ? "${var.primary_subdomain}.${var.dns_zone_name}" : "Not configured"
      ip       = module.primary_infrastructure.vm_public_ip
      role     = "PRIMARY"
    }
    dr = var.enable_dr ? {
      region   = var.dr_region
      url      = var.dns_zone_name != "" ? "http://${var.dr_subdomain}.${var.dns_zone_name}:5000" : module.dr_infrastructure[0].application_url
      dns_name = var.dns_zone_name != "" ? "${var.dr_subdomain}.${var.dns_zone_name}" : "Not configured"
      ip       = module.dr_infrastructure[0].vm_public_ip
      role     = "STANDBY"
    } : null
    status = var.enable_dr ? "Active" : "Disabled"
  }
}