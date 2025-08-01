#!/bin/bash

echo "=== Healthcare Demo Deployment ==="

if ! command -v terraform &> /dev/null; then
    echo "ERROR: Terraform not found. Installing..."
    sudo yum install -y yum-utils
    sudo yum-config-manager --add-repo https://rpm.releases.hashicorp.com/RHEL/hashicorp.repo
    sudo yum -y install terraform
fi

terraform init
terraform plan
terraform apply -auto-approve

echo ""
echo "=== DEPLOYMENT COMPLETE ==="
echo "Application URL: $(terraform output -raw application_url)"
echo "SSH Command: $(terraform output -raw ssh_command)"
echo "Wait 3 minutes for application to start after first boot."