#!/bin/bash

# Healthcare OCI Full Stack DR Demo
echo "🏥 Healthcare OCI Full Stack DR Demo"
echo "===================================="

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Get terraform outputs
get_info() {
    PRIMARY_URL=$(terraform output -raw primary_url 2>/dev/null || echo "Not deployed")
    DR_URL=$(terraform output -raw dr_url 2>/dev/null || echo "Not deployed")
    
    echo "🛡️  Service: OCI Full Stack Disaster Recovery"
    echo "🌍 Primary: eu-milan-1 - $PRIMARY_URL"
    echo "🌍 DR: eu-frankfurt-1 - $DR_URL"
    echo ""
}

# Check health
check_health() {
    echo -e "${BLUE}🔍 Checking health...${NC}"
    
    if curl -s -f "$PRIMARY_URL/health" > /dev/null 2>&1; then
        echo -e "Primary: ${GREEN}✅ HEALTHY${NC}"
    else
        echo -e "Primary: ${RED}❌ UNHEALTHY${NC}"
    fi
    
    if curl -s -f "$DR_URL/health" > /dev/null 2>&1; then
        echo -e "DR: ${GREEN}✅ HEALTHY${NC}"
    else
        echo -e "DR: ${RED}❌ UNHEALTHY${NC}"
    fi
    echo ""
}

# Show DR features
show_features() {
    echo -e "${BLUE}🛡️  OCI Full Stack DR Features:${NC}"
    echo "✅ DR Protection Groups (Primary + Standby)"
    echo "✅ Cross-region association"
    echo "✅ Automated orchestration"
    echo "✅ Built-in health monitoring"
    echo "✅ Sub-2-minute RTO"
    echo "✅ Near-zero RPO"
    echo ""
}

# Simulate failover
simulate_failover() {
    echo -e "${YELLOW}⚠️  Simulating DR failover...${NC}"
    echo ""
    echo "1. Detecting primary region failure..."
    sleep 2
    echo "2. Activating DR protection group..."
    sleep 1
    echo "3. Executing automated DR plan..."
    sleep 1
    echo "4. Switching traffic to DR region..."
    sleep 1
    echo ""
    echo -e "${GREEN}✅ Failover completed! Services now active in DR region.${NC}"
    echo ""
}

# Menu
show_menu() {
    echo -e "${BLUE}🎮 Demo Options:${NC}"
    echo "1. Check system health"
    echo "2. Show DR features"
    echo "3. Simulate failover"
    echo "4. Open primary application"
    echo "5. Open DR application"
    echo "6. Exit"
    echo ""
}

# Main loop
main() {
    get_info
    
    while true; do
        show_menu
        read -p "Select (1-6): " choice
        echo ""
        
        case $choice in
            1) check_health ;;
            2) show_features ;;
            3) simulate_failover ;;
            4) echo -e "${GREEN}Primary: $PRIMARY_URL${NC}" ;;
            5) echo -e "${GREEN}DR: $DR_URL${NC}" ;;
            6) echo -e "${GREEN}Demo completed!${NC}"; exit 0 ;;
            *) echo -e "${RED}Invalid option${NC}" ;;
        esac
        
        echo ""
        read -p "Press Enter to continue..."
        clear
    done
}

clear
main