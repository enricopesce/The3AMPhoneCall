# CLAUDE.md - Healthcare Patient Monitor with OCI Full Stack DR

## 🏥 Project Overview

This is "The3AMPhoneCall" - a healthcare patient monitoring system built with Oracle Cloud Infrastructure (OCI) Full Stack Disaster Recovery. The project demonstrates professional healthcare monitoring with automatic failover capabilities between two OCI regions.

## 🎯 Purpose & Context

**What this project does:**
- Monitors patient vital signs (heart rate, blood pressure, temperature)
- Provides real-time healthcare dashboard with patient status
- Implements OCI Full Stack DR for 99.9% uptime
- Offers professional DNS names for customer demonstrations
- Simulates realistic healthcare scenarios

**Why it exists:**
- Customer demonstrations of OCI Full Stack DR capabilities
- Healthcare compliance requiring high availability
- Professional presentation with clean URLs instead of IP addresses
- Educational example of multi-region cloud architecture

## 🏗️ Architecture

### **Multi-Region Setup**
- **Primary Region**: EU-Milan-1 (eu-milan-1)
- **DR Region**: EU-Frankfurt-1 (eu-frankfurt-1)
- **Service**: OCI Full Stack Disaster Recovery with protection groups
- **RTO**: Sub-2-minute recovery time objective
- **RPO**: Near-zero recovery point objective

### **Application Stack**
- **Backend**: Python Flask application
- **Database**: SQLite with sample patient data
- **Frontend**: Responsive HTML dashboard with real-time updates
- **Monitoring**: Built-in health endpoints and status tracking

### **DNS Implementation (Simplified)**
Two modes available:
1. **OCI DNS Mode**: Professional URLs (healthcare-demo.example.com)
2. **IP-Only Mode**: Direct IP access (for development/testing)

## 📁 Key Files & Their Purpose

### **Infrastructure as Code**
- `main.tf` - Main Terraform configuration with OCI resources
- `variables.tf` - All configurable parameters
- `outputs.tf` - Infrastructure outputs and DNS/IP information
- `terraform.tfvars` - Configuration values (modify this file)
- `modules/healthcare-region/` - Reusable regional infrastructure module

### **Deployment & Management**
- `deploy.sh` - One-command deployment script
- `destroy-auto.sh` - Automated destruction with DR protection group handling
- `demo.sh` - Interactive demonstration script

### **Documentation**
- `README.md` - Basic project information
- `DETAILED_DOCUMENTATION.md` - Comprehensive technical documentation
- `DNS_GUIDE.md` - DNS configuration guide
- `CLAUDE.md` - This file (for Claude instances)

## 🚀 Quick Start

### **1. Configure the System**
Edit `terraform.tfvars`:
```hcl
# DNS Configuration - Choose your mode
dns_zone_name = "healthcare-demo.example.com"  # Professional URLs
# dns_zone_name = ""                           # IP-only mode

# Regions (pre-configured for EU)
primary_region = "eu-milan-1"
dr_region      = "eu-frankfurt-1"
```

### **2. Deploy Infrastructure**
```bash
./deploy.sh
```

### **3. Run Demo**
```bash
./demo.sh
```

### **4. Clean Up**
```bash
./destroy-auto.sh
```

## 🌐 DNS Configuration

### **Professional Mode (DNS Enabled)**
```hcl
dns_zone_name = "healthcare-demo.example.com"
```
**Result:**
- Main: `http://healthcare-demo.example.com:5000`
- Primary: `http://primary.healthcare-demo.example.com:5000`
- DR: `http://dr.healthcare-demo.example.com:5000`
- Demo script shows 8 options

### **Development Mode (IP-Only)**
```hcl
dns_zone_name = ""
```
**Result:**
- Primary: `http://129.152.14.119:5000` (example IP)
- DR: `http://138.2.190.208:5000` (example IP)
- Demo script shows 6 options

## 🛠️ Common Tasks

### **Deploy with DNS**
1. Set `dns_zone_name = "your-domain.com"` in terraform.tfvars
2. Run `./deploy.sh`
3. Configure your domain registrar with OCI nameservers (shown in output)

### **Deploy IP-Only**
1. Set `dns_zone_name = ""` in terraform.tfvars
2. Run `./deploy.sh`
3. Access via IP addresses shown in output

### **Switch Between Modes**
Simply change `dns_zone_name` in terraform.tfvars and run `terraform apply -auto-approve`

### **Troubleshoot Deployment Issues**
- **DR Protection Group errors**: Use `./destroy-auto.sh` instead of direct terraform destroy
- **DNS zone failures**: Switch to IP-only mode for testing
- **Application not starting**: Wait 2-3 minutes after deployment for app initialization

## 🎮 Demo Script Features

The `demo.sh` script provides:
- **System Health Checks**: Test both regions
- **DR Feature Overview**: Explain Full Stack DR capabilities  
- **Failover Simulation**: Demonstrate DR scenarios
- **Application Access**: Direct links to running applications
- **DNS Information**: Show configured domains and nameservers (when DNS enabled)

## 📊 Healthcare Application Features

### **Patient Dashboard**
- Real-time patient vital signs monitoring
- Color-coded status indicators (Stable/Monitoring/Alert)
- Automatic vital signs simulation
- Region-aware patient data
- Professional healthcare UI design

### **API Endpoints**
- `/health` - System health check
- `/api/patients` - Patient data JSON
- `/api/simulate_vitals` - Trigger vital signs update
- `/` - Main dashboard

## ⚠️ Important Notes

### **DNS Limitations**
- OCI DNS zone creation may fail with permission issues
- Use external DNS providers for production
- IP-only mode always works as fallback

### **DR Protection Groups**
- Must be disassociated before deletion
- `destroy-auto.sh` handles this automatically
- Never use `terraform destroy` directly - it will fail

### **Security**
- Applications run on port 5000 (HTTP only)
- Firewall disabled for demo purposes
- Not suitable for production without security hardening

### **Regional Considerations**
- EU regions used for GDPR compliance
- Change regions in terraform.tfvars if needed
- Ensure both regions support OCI Full Stack DR

## 🤝 Working with This Project

### **When You See DNS Errors**
1. Switch to IP-only mode: `dns_zone_name = ""`
2. Deploy and test functionality
3. DNS is optional - IP access always works

### **When Deployment Fails**
1. Check if resources already exist
2. Use `terraform state list` to see current resources
3. Use `./destroy-auto.sh` for clean slate

### **When Demo Script Behaves Unexpectedly**
1. Check if infrastructure is fully deployed
2. Wait 2-3 minutes for applications to start
3. Verify outputs with `terraform output`

### **When You Need to Modify**
1. Always check existing patterns in the code
2. Follow the modular structure (main.tf → modules)
3. Update both IP and DNS outputs when changing resources
4. Test both DNS and IP-only modes

## 🎯 Success Criteria

A successful deployment should show:
- ✅ Terraform apply completes without errors
- ✅ Both regions show "HEALTHY" in demo script health check
- ✅ Demo script shows appropriate number of options (6 for IP, 8 for DNS)
- ✅ Applications accessible via provided URLs
- ✅ Patient dashboard displays sample data

## 📚 Additional Resources

- `DETAILED_DOCUMENTATION.md` - Complete technical reference
- `DNS_GUIDE.md` - DNS configuration scenarios
- `README.md` - Basic project overview
- OCI Full Stack DR documentation: https://docs.oracle.com/en-us/iaas/disaster-recovery/

---

**🏥 This project demonstrates enterprise-grade healthcare monitoring with disaster recovery capabilities suitable for customer demonstrations and educational purposes.**