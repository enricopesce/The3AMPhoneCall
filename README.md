# Healthcare Patient Monitor - OCI Full Stack Disaster Recovery

A healthcare patient monitoring application demonstrating **Oracle Cloud Infrastructure Full Stack Disaster Recovery** capabilities.

## 🛡️ Architecture

- **Service**: Oracle Cloud Infrastructure Full Stack Disaster Recovery
- **Primary Region**: eu-milan-1  
- **DR Region**: eu-frankfurt-1
- **RTO**: < 2 minutes
- **RPO**: Near-zero

## 🚀 Quick Start

```bash
# Deploy infrastructure
./deploy.sh

# Run interactive demo
./demo.sh

# Destroy everything (automated)
./destroy-auto.sh
```

## 📋 What Gets Deployed

### Infrastructure (Per Region)
- VCN with public subnet
- Compute instance with healthcare application
- Security groups and networking

### OCI Full Stack DR
- DR Protection Groups (Primary + Standby)
- Cross-region association
- Object Storage for DR logs
- Automated orchestration

### Healthcare Application
- Real-time patient vital signs monitoring
- DR-aware health endpoints
- Interactive web dashboard with region display
- Automatic data simulation every 8 seconds

## 🔧 Configuration

Edit `terraform.tfvars` before deployment:

```hcl
compartment_ocid = "your-compartment-ocid"
primary_region   = "eu-milan-1"
dr_region        = "eu-frankfurt-1"
enable_dr        = true
ssh_public_key   = "ssh-rsa AAAAB3... your-key"
```

## 🏥 Application Access

After deployment:
- **Primary**: `http://<primary-ip>:5000`
- **DR**: `http://<dr-ip>:5000`
- **Health Checks**: `/health` endpoint on both

## 📁 Project Structure

```
.
├── main.tf                    # OCI Full Stack DR orchestration
├── variables.tf               # Configuration variables
├── outputs.tf                 # Deployment outputs
├── terraform.tfvars           # Your configuration values
├── modules/healthcare-region/ # Reusable regional infrastructure
│   ├── main.tf               # Regional infrastructure definition
│   ├── variables.tf          # Regional parameters
│   ├── outputs.tf            # Regional outputs
│   ├── user_data.sh          # Application installation script
│   └── versions.tf           # Provider versions
├── deploy.sh                 # Automated deployment
├── demo.sh                   # Interactive demonstration
├── destroy-auto.sh           # Automated cleanup (handles DR)
├── README.md                 # This file
└── DETAILED_DOCUMENTATION.md # Complete technical guide
```

## 🛡️ Key Features

- **Native OCI Service**: Uses official Full Stack Disaster Recovery
- **Automated Association**: Cross-region protection group setup
- **Zero Manual Steps**: Fully automated deployment and destruction
- **Health Monitoring**: Continuous application and infrastructure validation
- **Enterprise RTO/RPO**: Sub-2-minute recovery objectives
- **Customer Demo Ready**: Interactive demonstration capabilities

## 📝 Prerequisites

### Required
- Terraform installed (`terraform --version`)
- OCI CLI configured (`oci setup config`)
- SSH key pair in project directory (`id_rsa.pub`)

### Permissions
- OCI compartment access
- Disaster Recovery service permissions
- Compute, Networking, and Object Storage permissions

## 🎮 Demo Features

The `./demo.sh` script provides:
1. **System Health Checks** - Real-time status monitoring
2. **DR Feature Overview** - Full Stack DR capabilities
3. **Failover Simulation** - Automated disaster scenario
4. **Live Application Access** - Direct links to both regions

## 🗑️ Automated Cleanup

The `./destroy-auto.sh` script:
- ✅ **Auto-detects** DR protection groups
- ✅ **Automatically disassociates** DR components via OCI CLI
- ✅ **Handles all dependencies** in correct order
- ✅ **Multiple retry strategies** for stubborn resources
- ✅ **Verifies complete cleanup** and provides summary
- ✅ **Zero manual intervention** required

## 📖 Documentation

- **README.md** (this file) - Quick start and overview
- **DETAILED_DOCUMENTATION.md** - Complete technical documentation with code explanations

## 🆘 Troubleshooting

### Common Issues
- **OCI CLI not configured**: Run `oci setup config`
- **SSH key missing**: Generate with `ssh-keygen -t rsa -f id_rsa`
- **Permission errors**: Verify OCI compartment and service permissions
- **Destruction fails**: The `destroy-auto.sh` script handles all DR issues automatically

### Support
- Check OCI Console for resource status
- Review Terraform state: `terraform state list`
- Verify OCI CLI: `oci iam user get --user-id $(oci iam user list --query 'data[0].id' --raw-output)`

---

**Enterprise-grade disaster recovery deployed in minutes with zero manual steps!**