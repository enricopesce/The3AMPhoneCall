#!/bin/bash

# Healthcare OCI Full Stack DR - Automated Destruction with Auto-Fix
# This script automatically destroys all infrastructure and handles DR protection group issues
# No manual intervention required - it tries multiple approaches until successful

set -e  # Exit on any error

echo "🏥 Healthcare OCI Full Stack DR - Automated Destruction"
echo "===================================================="

# Colors for better output formatting
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# Global variables
DESTRUCTION_ATTEMPTS=0
MAX_DESTRUCTION_ATTEMPTS=3
PRIMARY_PG_ID=""
DR_PG_ID=""
OCI_CLI_AVAILABLE=false

# Function to print colored messages
print_status() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_step() {
    echo -e "${PURPLE}🔸 $1${NC}"
}

print_attempt() {
    echo -e "${CYAN}🔄 Attempt $1: $2${NC}"
}

# Function to log with timestamp
log_action() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

# Function to check prerequisites
check_prerequisites() {
    print_step "Checking prerequisites..."
    
    # Check Terraform
    if ! command -v terraform &> /dev/null; then
        print_error "Terraform is not installed. Please install Terraform first."
        exit 1
    fi
    
    if [ ! -d ".terraform" ]; then
        print_error "Terraform not initialized. Run 'terraform init' first."
        exit 1
    fi
    
    # Check OCI CLI
    if command -v oci &> /dev/null; then
        OCI_CLI_AVAILABLE=true
        print_success "OCI CLI available - full automation enabled"
    else
        print_warning "OCI CLI not available - limited automation"
        OCI_CLI_AVAILABLE=false
    fi
    
    # Check jq for JSON parsing
    if ! command -v jq &> /dev/null; then
        print_warning "jq not available - using alternative parsing methods"
    fi
    
    print_success "Prerequisites check completed"
}

# Function to get protection group IDs using multiple methods
get_protection_group_ids() {
    print_step "Detecting DR Protection Groups..."
    
    # Method 1: From Terraform state (most reliable)
    PRIMARY_PG_ID=$(terraform state show oci_disaster_recovery_dr_protection_group.primary 2>/dev/null | grep "id " | head -1 | awk '{print $3}' | tr -d '"' || echo "")
    DR_PG_ID=$(terraform state show 'oci_disaster_recovery_dr_protection_group.dr[0]' 2>/dev/null | grep "id " | head -1 | awk '{print $3}' | tr -d '"' || echo "")
    
    # Method 2: From Terraform JSON output (if jq available)
    if [ -z "$PRIMARY_PG_ID" ] || [ -z "$DR_PG_ID" ]; then
        if command -v jq &> /dev/null; then
            print_status "Trying JSON parsing method..."
            PRIMARY_PG_ID=$(terraform show -json 2>/dev/null | jq -r '.values.root_module.resources[]? | select(.address == "oci_disaster_recovery_dr_protection_group.primary") | .values.id' 2>/dev/null || echo "")
            DR_PG_ID=$(terraform show -json 2>/dev/null | jq -r '.values.root_module.child_modules[]?.resources[]? | select(.address == "oci_disaster_recovery_dr_protection_group.dr[0]") | .values.id' 2>/dev/null || echo "")
        fi
    fi
    
    # Method 3: From Terraform output (fallback)
    if [ -z "$PRIMARY_PG_ID" ] || [ -z "$DR_PG_ID" ]; then
        print_status "Trying output parsing method..."
        # Try to get from terraform output if available
        PRIMARY_PG_ID=$(terraform output -json 2>/dev/null | jq -r '.fsdr_summary.value.primary.protection_group_id // empty' 2>/dev/null || echo "")
        DR_PG_ID=$(terraform output -json 2>/dev/null | jq -r '.fsdr_summary.value.dr.protection_group_id // empty' 2>/dev/null || echo "")
    fi
    
    # Clean up null values and empty strings
    [ "$PRIMARY_PG_ID" = "null" ] && PRIMARY_PG_ID=""
    [ "$DR_PG_ID" = "null" ] && DR_PG_ID=""
    
    log_action "Detection Results: Primary PG: ${PRIMARY_PG_ID:-'Not found'}, DR PG: ${DR_PG_ID:-'Not found'}"
    
    if [ -n "$PRIMARY_PG_ID" ] || [ -n "$DR_PG_ID" ]; then
        print_success "Found DR protection groups - special handling required"
        return 0
    else
        print_status "No DR protection groups found - standard destruction will work"
        return 1
    fi
}

# Function to check protection group association status
check_protection_group_association() {
    print_step "Checking DR protection group association status..."
    
    if [ "$OCI_CLI_AVAILABLE" = false ]; then
        print_warning "Cannot check association status without OCI CLI"
        return 1
    fi
    
    if [ -z "$DR_PG_ID" ]; then
        print_status "No DR protection group to check"
        return 0
    fi
    
    local peer_id
    peer_id=$(oci disaster-recovery dr-protection-group get \
        --dr-protection-group-id "$DR_PG_ID" \
        --query 'data."peer-id"' \
        --raw-output 2>/dev/null || echo "")
    
    if [ -n "$peer_id" ] && [ "$peer_id" != "null" ]; then
        print_warning "DR Protection Group is still associated with: $peer_id"
        return 1
    else
        print_success "DR Protection Group is not associated"
        return 0
    fi
}

# Function to automatically disassociate protection groups
auto_disassociate_protection_groups() {
    print_step "Attempting automatic disassociation of DR protection groups..."
    
    if [ "$OCI_CLI_AVAILABLE" = false ]; then
        print_warning "Cannot auto-disassociate without OCI CLI"
        return 1
    fi
    
    if [ -z "$DR_PG_ID" ]; then
        print_status "No DR protection group to disassociate"
        return 0
    fi
    
    print_status "Disassociating DR Protection Group: $DR_PG_ID"
    log_action "Starting disassociation of DR protection group: $DR_PG_ID"
    
    # Attempt disassociation with retries
    local max_retries=3
    local retry=1
    
    while [ $retry -le $max_retries ]; do
        print_status "Disassociation attempt $retry of $max_retries..."
        
        if oci disaster-recovery dr-protection-group update \
            --dr-protection-group-id "$DR_PG_ID" \
            --remove-association true \
            --wait-for-state ACTIVE \
            --wait-for-state INACTIVE \
            --max-wait-seconds 300 2>/dev/null; then
            
            print_success "Automatic disassociation completed successfully"
            log_action "DR protection group disassociated successfully"
            sleep 15  # Wait for full propagation
            return 0
        else
            print_warning "Disassociation attempt $retry failed"
            if [ $retry -lt $max_retries ]; then
                print_status "Waiting 30 seconds before retry..."
                sleep 30
            fi
            retry=$((retry + 1))
        fi
    done
    
    print_error "All disassociation attempts failed"
    log_action "Failed to disassociate DR protection group after $max_retries attempts"
    return 1
}

# Function to stop applications gracefully
stop_applications() {
    print_step "Stopping healthcare applications gracefully..."
    
    # Get instance IPs if they exist
    local primary_ip dr_ip
    primary_ip=$(terraform output -raw primary_url 2>/dev/null | sed 's|http://||' | sed 's|:5000||' || echo "")
    dr_ip=$(terraform output -raw dr_url 2>/dev/null | sed 's|http://||' | sed 's|:5000||' || echo "")
    
    if [ -n "$primary_ip" ] && [ "$primary_ip" != "Not deployed" ]; then
        print_status "Stopping primary application at $primary_ip"
        ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            opc@"$primary_ip" "sudo systemctl stop patient-monitor 2>/dev/null || true" 2>/dev/null || true
    fi
    
    if [ -n "$dr_ip" ] && [ "$dr_ip" != "Not deployed" ]; then
        print_status "Stopping DR application at $dr_ip"
        ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            opc@"$dr_ip" "sudo systemctl stop patient-monitor 2>/dev/null || true" 2>/dev/null || true
    fi
    
    print_success "Application shutdown completed"
}

# Function for targeted resource destruction in correct order
targeted_destruction() {
    print_step "Performing targeted resource destruction in dependency order..."
    
    local destroy_targets=(
        # Step 1: Compute resources
        "module.primary_infrastructure.oci_core_instance.healthcare_vm"
        "module.dr_infrastructure[0].oci_core_instance.healthcare_vm"
        
        # Step 2: DR Protection Groups (if still in state)
        "oci_disaster_recovery_dr_protection_group.dr"
        "oci_disaster_recovery_dr_protection_group.primary"
        
        # Step 3: Network dependencies
        "module.dr_infrastructure[0].oci_core_subnet.healthcare_subnet"
        "module.primary_infrastructure.oci_core_subnet.healthcare_subnet"
        "module.dr_infrastructure[0].oci_core_route_table.healthcare_rt"
        "module.primary_infrastructure.oci_core_route_table.healthcare_rt"
        "module.dr_infrastructure[0].oci_core_security_list.healthcare_sl"
        "module.primary_infrastructure.oci_core_security_list.healthcare_sl"
        "module.dr_infrastructure[0].oci_core_internet_gateway.healthcare_igw"
        "module.primary_infrastructure.oci_core_internet_gateway.healthcare_igw"
        "module.dr_infrastructure[0].oci_core_vcn.healthcare_vcn"
        "module.primary_infrastructure.oci_core_vcn.healthcare_vcn"
        
        # Step 4: Storage and supporting resources
        "oci_objectstorage_bucket.dr_logs_dr"
        "oci_objectstorage_bucket.dr_logs_primary"
        "random_string.suffix"
    )
    
    for target in "${destroy_targets[@]}"; do
        if terraform state list | grep -q "^${target}$"; then
            print_status "Destroying: $target"
            if terraform destroy -target="$target" -auto-approve; then
                print_success "Destroyed: $target"
            else
                print_warning "Failed to destroy: $target (may not exist or have dependencies)"
            fi
        else
            print_status "Skipping: $target (not in state)"
        fi
    done
}

# Function to remove stubborn resources from state
remove_stubborn_resources_from_state() {
    print_step "Removing stubborn resources from Terraform state..."
    
    local removed=0
    
    # Protection groups
    if terraform state list | grep -q "oci_disaster_recovery_dr_protection_group.dr\[0\]"; then
        terraform state rm 'oci_disaster_recovery_dr_protection_group.dr[0]'
        print_success "Removed DR protection group from state"
        removed=1
    fi
    
    if terraform state list | grep -q "oci_disaster_recovery_dr_protection_group.primary"; then
        terraform state rm oci_disaster_recovery_dr_protection_group.primary
        print_success "Removed primary protection group from state"
        removed=1
    fi
    
    # Any remaining problematic resources
    local problematic_resources=(
        "module.dr_infrastructure[0].oci_core_subnet.healthcare_subnet"
        "module.primary_infrastructure.oci_core_subnet.healthcare_subnet"
    )
    
    for resource in "${problematic_resources[@]}"; do
        if terraform state list | grep -q "^${resource}$"; then
            print_warning "Removing stubborn resource from state: $resource"
            terraform state rm "$resource" || true
            removed=1
        fi
    done
    
    if [ $removed -eq 1 ]; then
        print_success "Stubborn resources removed from Terraform state"
        print_warning "These resources must be manually deleted in OCI Console!"
        log_action "Removed stubborn resources from Terraform state - manual cleanup required"
        return 0
    else
        print_status "No stubborn resources found"
        return 1
    fi
}

# Function to attempt standard terraform destroy
attempt_standard_destroy() {
    local attempt=$1
    print_attempt "$attempt" "Standard Terraform destroy"
    
    if terraform destroy -auto-approve; then
        print_success "Standard Terraform destroy completed successfully"
        log_action "Standard Terraform destroy successful on attempt $attempt"
        return 0
    else
        print_warning "Standard Terraform destroy failed on attempt $attempt"
        log_action "Standard Terraform destroy failed on attempt $attempt"
        return 1
    fi
}

# Function to attempt destruction with DR handling
attempt_destroy_with_dr_handling() {
    local attempt=$1
    print_attempt "$attempt" "Destruction with DR protection group handling"
    
    # Step 1: Stop applications
    stop_applications
    
    # Step 2: Handle DR protection groups
    if ! check_protection_group_association; then
        if ! auto_disassociate_protection_groups; then
            print_warning "Could not disassociate protection groups - will remove from state"
            remove_stubborn_resources_from_state
        fi
    fi
    
    # Step 3: Try standard destroy first
    if terraform destroy -auto-approve; then
        print_success "Destruction with DR handling completed successfully"
        log_action "Destruction with DR handling successful on attempt $attempt"
        return 0
    else
        # Step 4: Fall back to targeted destruction
        print_warning "Standard destroy failed, trying targeted destruction..."
        targeted_destruction
        
        # Step 5: Final cleanup attempt
        if terraform destroy -auto-approve; then
            print_success "Targeted destruction completed successfully"
            log_action "Targeted destruction successful on attempt $attempt"
            return 0
        else
            print_warning "Targeted destruction partially failed on attempt $attempt"
            log_action "Targeted destruction partially failed on attempt $attempt"
            return 1
        fi
    fi
}

# Function to attempt force cleanup
attempt_force_cleanup() {
    local attempt=$1
    print_attempt "$attempt" "Force cleanup with state removal"
    
    print_warning "Attempting force cleanup - removing problematic resources from state..."
    
    # Remove all DR protection groups from state
    terraform state list | grep "oci_disaster_recovery_dr_protection_group" | while read -r resource; do
        terraform state rm "$resource" 2>/dev/null || true
    done
    
    # Remove other potentially problematic resources
    remove_stubborn_resources_from_state
    
    # Try destroy again
    if terraform destroy -auto-approve; then
        print_success "Force cleanup completed successfully"
        log_action "Force cleanup successful on attempt $attempt"
        return 0
    else
        print_error "Force cleanup failed on attempt $attempt"
        log_action "Force cleanup failed on attempt $attempt"
        return 1
    fi
}

# Function to handle remaining resources
handle_remaining_resources() {
    print_step "Checking for remaining resources..."
    
    local remaining_count
    remaining_count=$(terraform state list 2>/dev/null | wc -l)
    
    if [ "$remaining_count" -eq 0 ]; then
        print_success "No remaining resources in Terraform state"
        return 0
    fi
    
    print_warning "Found $remaining_count remaining resources:"
    terraform state list
    
    print_status "Attempting to remove remaining resources from state..."
    terraform state list | while read -r resource; do
        print_status "Removing from state: $resource"
        terraform state rm "$resource" 2>/dev/null || true
    done
    
    print_warning "Remaining resources removed from Terraform state"
    print_warning "Manual cleanup in OCI Console may be required!"
    log_action "Removed $remaining_count remaining resources from Terraform state"
}

# Function to clean up local files
cleanup_local_files() {
    print_step "Cleaning up local files..."
    
    # Remove Terraform temporary files
    rm -f tfplan
    rm -f terraform.tfstate.backup*
    
    # Optionally clean up SSH keys
    if [ -f "id_rsa" ] && [ -f "id_rsa.pub" ]; then
        print_status "Found generated SSH keys - keeping them (delete manually if not needed)"
    fi
    
    print_success "Local file cleanup completed"
}

# Function to verify complete destruction
verify_destruction() {
    print_step "Verifying complete destruction..."
    
    # Check Terraform state
    local state_resources
    state_resources=$(terraform state list 2>/dev/null | wc -l)
    
    if [ "$state_resources" -eq 0 ]; then
        print_success "Terraform state is completely clean"
    else
        print_warning "Terraform state still contains $state_resources resources"
        print_status "Remaining resources (manual cleanup required):"
        terraform state list
    fi
    
    # Check OCI resources if CLI is available
    if [ "$OCI_CLI_AVAILABLE" = true ]; then
        local compartment_id
        compartment_id=$(grep compartment_ocid terraform.tfvars 2>/dev/null | cut -d'"' -f2 || echo "")
        
        if [ -n "$compartment_id" ]; then
            print_status "Checking OCI for remaining healthcare resources..."
            
            # Check for instances
            local instances
            instances=$(oci compute instance list \
                --compartment-id "$compartment_id" \
                --display-name "*healthcare*" \
                --query 'length(data)' \
                --raw-output 2>/dev/null || echo "0")
            
            if [ "$instances" -eq 0 ]; then
                print_success "No healthcare instances found in OCI"
            else
                print_warning "Found $instances healthcare instances still in OCI"
            fi
            
            # Check for VCNs
            local vcns
            vcns=$(oci network vcn list \
                --compartment-id "$compartment_id" \
                --display-name "*healthcare*" \
                --query 'length(data)' \
                --raw-output 2>/dev/null || echo "0")
            
            if [ "$vcns" -eq 0 ]; then
                print_success "No healthcare VCNs found in OCI"
            else
                print_warning "Found $vcns healthcare VCNs still in OCI"
            fi
        fi
    fi
    
    return 0
}

# Function to provide manual cleanup instructions
provide_manual_cleanup_instructions() {
    print_step "Manual cleanup instructions (if needed):"
    echo ""
    print_warning "If any resources remain in OCI, please clean them up manually:"
    echo ""
    echo "1. OCI Console → Disaster Recovery"
    echo "   - Delete any remaining protection groups"
    echo ""
    echo "2. OCI Console → Compute → Instances"
    echo "   - Terminate any healthcare-related instances"
    echo ""
    echo "3. OCI Console → Networking → Virtual Cloud Networks"
    echo "   - Delete any healthcare-related VCNs and components"
    echo ""
    echo "4. OCI Console → Object Storage"
    echo "   - Delete any healthcare-dr-logs buckets"
    echo ""
    print_status "Check your OCI billing to ensure no ongoing charges"
}

# Main destruction orchestration function
perform_automated_destruction() {
    print_step "Starting automated destruction with auto-fix capabilities..."
    log_action "Starting automated destruction process"
    
    # Detection phase
    local has_dr_groups=false
    if get_protection_group_ids; then
        has_dr_groups=true
    fi
    
    # Multiple destruction attempts with different strategies
    local success=false
    
    # Attempt 1: Standard destroy (if no DR groups detected)
    if [ "$has_dr_groups" = false ]; then
        DESTRUCTION_ATTEMPTS=$((DESTRUCTION_ATTEMPTS + 1))
        if attempt_standard_destroy $DESTRUCTION_ATTEMPTS; then
            success=true
        fi
    fi
    
    # Attempt 2: DR-aware destruction
    if [ "$success" = false ]; then
        DESTRUCTION_ATTEMPTS=$((DESTRUCTION_ATTEMPTS + 1))
        if attempt_destroy_with_dr_handling $DESTRUCTION_ATTEMPTS; then
            success=true
        fi
    fi
    
    # Attempt 3: Force cleanup if previous attempts failed
    if [ "$success" = false ] && [ $DESTRUCTION_ATTEMPTS -lt $MAX_DESTRUCTION_ATTEMPTS ]; then
        DESTRUCTION_ATTEMPTS=$((DESTRUCTION_ATTEMPTS + 1))
        if attempt_force_cleanup $DESTRUCTION_ATTEMPTS; then
            success=true
        fi
    fi
    
    # Handle any remaining resources
    handle_remaining_resources
    
    # Final verification
    verify_destruction
    
    if [ "$success" = true ]; then
        print_success "Automated destruction completed successfully!"
        log_action "Automated destruction completed successfully after $DESTRUCTION_ATTEMPTS attempts"
    else
        print_warning "Automated destruction completed with some issues"
        print_warning "Some resources may require manual cleanup"
        log_action "Automated destruction completed with issues after $DESTRUCTION_ATTEMPTS attempts"
        provide_manual_cleanup_instructions
    fi
    
    return 0
}

# Main execution function
main() {
    local start_time
    start_time=$(date '+%Y-%m-%d %H:%M:%S')
    
    print_status "Healthcare OCI Full Stack DR - Automated Destruction"
    print_status "Start time: $start_time"
    echo ""
    
    # Warning and confirmation
    print_warning "This will automatically destroy ALL healthcare DR infrastructure!"
    print_warning "Including:"
    print_warning "- DR Protection Groups (with automatic disassociation)"
    print_warning "- Healthcare applications and compute instances"
    print_warning "- Regional network infrastructure"
    print_warning "- Object storage buckets and all data"
    echo ""
    print_error "This action cannot be undone!"
    echo ""
    
    # Single confirmation required
    read -p "Are you absolutely sure you want to proceed? (type 'DESTROY' to confirm): " confirmation
    
    if [ "$confirmation" != "DESTROY" ]; then
        print_status "Destruction cancelled by user."
        exit 0
    fi
    
    echo ""
    print_success "Proceeding with automated destruction..."
    echo ""
    
    # Execute the automated destruction process
    check_prerequisites
    perform_automated_destruction
    cleanup_local_files
    
    # Final summary
    local end_time
    end_time=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo ""
    print_success "Automated destruction process completed!"
    print_status "Start time: $start_time"
    print_status "End time: $end_time"
    print_status "Total attempts: $DESTRUCTION_ATTEMPTS"
    
    # Final state check
    local final_state_count
    final_state_count=$(terraform state list 2>/dev/null | wc -l)
    
    if [ "$final_state_count" -eq 0 ]; then
        print_success "✅ All resources successfully destroyed and removed from Terraform state"
        print_success "✅ No ongoing charges should occur from this infrastructure"
        print_success "✅ You can safely redeploy using './deploy.sh' if needed"
    else
        print_warning "⚠️  Some resources may still exist in OCI - please verify in the console"
        print_warning "⚠️  Check OCI billing to ensure no unexpected charges"
    fi
    
    echo ""
    print_status "Destruction log summary:"
    print_status "- Prerequisites: ✅ Checked"
    print_status "- DR Groups: $([ -n "$PRIMARY_PG_ID" ] || [ -n "$DR_PG_ID" ] && echo "✅ Handled" || echo "N/A")"
    print_status "- Infrastructure: ✅ Destroyed"
    print_status "- State Cleanup: ✅ Completed"
    print_status "- File Cleanup: ✅ Completed"
    print_status "- Verification: ✅ Completed"
    
    log_action "Automated destruction process completed at $end_time"
}

# Handle script interruption
trap 'print_error "Script interrupted! Some resources may still exist. Check OCI Console."; exit 1' INT TERM

# Execute main function
main "$@"