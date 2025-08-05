#!/bin/bash

# Healthcare OCI Full Stack Disaster Recovery Deployment
echo "🏥 Healthcare Patient Monitor - OCI Full Stack DR"
echo "================================================="

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Check terraform
if ! command -v terraform &> /dev/null; then
    echo -e "${RED}❌ Terraform not found. Please install Terraform first.${NC}"
    exit 1
fi

# Initialize and plan
echo -e "${BLUE}🔧 Initializing Terraform...${NC}"
terraform init

echo -e "${BLUE}📋 Planning deployment...${NC}"
terraform plan -var-file="terraform.tfvars" -out=tfplan

echo ""
echo -e "${YELLOW}⚠️  About to deploy:${NC}"
echo "- Service: OCI Full Stack Disaster Recovery"
echo "- Primary: eu-milan-1"
echo "- DR: eu-frankfurt-1"
echo "- Protection Groups: Primary + DR with association"
echo ""

read -p "Deploy? (y/N): " -n 1 -r
echo ""

if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${BLUE}🚀 Deploying...${NC}"
    terraform apply tfplan
    
    echo ""
    echo -e "${GREEN}✅ Deployment completed!${NC}"
    echo ""
    
    # Show outputs
    PRIMARY_URL=$(terraform output -raw primary_url 2>/dev/null || echo "Not available")
    DR_URL=$(terraform output -raw dr_url 2>/dev/null || echo "Not available")
    
    echo -e "${BLUE}📊 Deployment Summary:${NC}"
    echo "Primary: $PRIMARY_URL"
    echo "DR: $DR_URL"
    echo ""
    
    echo -e "${YELLOW}⏳ Waiting for applications (2-3 minutes)...${NC}"
    sleep 180
    
    echo -e "${GREEN}🎉 OCI Full Stack DR Environment Ready!${NC}"
    echo ""
    echo "Next steps:"
    echo "1. Primary: $PRIMARY_URL"
    echo "2. DR: $DR_URL"
    echo "3. Demo: ./demo.sh"
    
else
    echo -e "${YELLOW}Deployment cancelled.${NC}"
    rm -f tfplan
fi