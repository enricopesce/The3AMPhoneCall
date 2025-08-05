# Primary Region Outputs
output "primary_url" {
  description = "Primary application URL"
  value       = module.primary_infrastructure.application_url
}

output "primary_ssh" {
  description = "SSH command for primary region"
  value       = module.primary_infrastructure.ssh_command
}

# DR Region Outputs
output "dr_url" {
  description = "DR application URL"
  value       = var.enable_dr ? module.dr_infrastructure[0].application_url : "DR not enabled"
}

output "dr_ssh" {
  description = "SSH command for DR region"
  value       = var.enable_dr ? module.dr_infrastructure[0].ssh_command : "DR not enabled"
}

# Full Stack DR Summary
output "fsdr_summary" {
  description = "Full Stack Disaster Recovery summary"
  value = {
    service = "OCI Full Stack Disaster Recovery"
    primary = {
      region = var.primary_region
      url    = module.primary_infrastructure.application_url
      role   = "PRIMARY"
    }
    dr = var.enable_dr ? {
      region = var.dr_region
      url    = module.dr_infrastructure[0].application_url
      role   = "STANDBY"
    } : null
    status = var.enable_dr ? "Active" : "Disabled"
  }
}