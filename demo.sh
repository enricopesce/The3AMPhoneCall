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
    MAIN_URL=$(terraform output -raw main_url 2>/dev/null || echo "Not deployed")
    DNS_ZONE=$(terraform output -raw dns_zone_name 2>/dev/null || echo "Not configured")
    
    echo "🛡️  Service: OCI Full Stack Disaster Recovery"
    
    if [ "$DNS_ZONE" != "Not configured" ] && [ "$DNS_ZONE" != "" ]; then
        echo "🌐 DNS Zone: $DNS_ZONE"
        echo "🏥 Main Application: $MAIN_URL"
        echo "🌍 Primary: eu-milan-1 - $PRIMARY_URL"
        echo "🌍 DR: eu-frankfurt-1 - $DR_URL"
    else
        echo "🌍 Primary: eu-milan-1 - $PRIMARY_URL"
        echo "🌍 DR: eu-frankfurt-1 - $DR_URL"
        echo "ℹ️  Using IP addresses (DNS not configured)"
    fi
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
    if [ "$DNS_ZONE" != "Not configured" ] && [ "$DNS_ZONE" != "" ]; then
        echo "4. Open main application (${MAIN_URL})"
        echo "5. Open primary application (${PRIMARY_URL})"
        echo "6. Open DR application (${DR_URL})"
        echo "7. Show DNS information"
        echo "8. Exit"
    else
        echo "4. Open primary application"
        echo "5. Open DR application"
        echo "6. Exit"
    fi
    echo ""
}

# Show DNS information
show_dns_info() {
    echo -e "${BLUE}🌐 DNS Configuration:${NC}"
    echo "Zone Name: $DNS_ZONE"
    echo "Main URL: $MAIN_URL"
    echo "Primary URL: $PRIMARY_URL"
    echo "DR URL: $DR_URL"
    echo ""
    
    if [ "$DNS_ZONE" != "Not configured" ] && [ "$DNS_ZONE" != "" ]; then
        echo -e "${BLUE}DNS Records Created:${NC}"
        echo "✅ $DNS_ZONE → Primary region"
        echo "✅ primary.$DNS_ZONE → Primary region"
        echo "✅ dr.$DNS_ZONE → DR region"
        echo ""
        
        # Show nameservers if available
        local nameservers
        nameservers=$(terraform output -json dns_zone_nameservers 2>/dev/null | jq -r '.[]?' 2>/dev/null | head -2)
        if [ -n "$nameservers" ]; then
            echo -e "${BLUE}DNS Zone Nameservers:${NC}"
            echo "$nameservers" | while read -r ns; do
                [ -n "$ns" ] && echo "  $ns"
            done
            echo ""
            echo -e "${YELLOW}Note: Configure your domain registrar to use these nameservers${NC}"
        fi
    fi
    echo ""
}

# Main loop
main() {
    get_info
    
    while true; do
        show_menu
        if [ "$DNS_ZONE" != "Not configured" ] && [ "$DNS_ZONE" != "" ]; then
            read -p "Select (1-8): " choice
        else
            read -p "Select (1-6): " choice
        fi
        echo ""
        
        if [ "$DNS_ZONE" != "Not configured" ] && [ "$DNS_ZONE" != "" ]; then
            # DNS-enabled menu
            case $choice in
                1) check_health ;;
                2) show_features ;;
                3) simulate_failover ;;
                4) echo -e "${GREEN}Main Application: $MAIN_URL${NC}" ;;
                5) echo -e "${GREEN}Primary: $PRIMARY_URL${NC}" ;;
                6) echo -e "${GREEN}DR: $DR_URL${NC}" ;;
                7) show_dns_info ;;
                8) echo -e "${GREEN}Demo completed!${NC}"; exit 0 ;;
                *) echo -e "${RED}Invalid option${NC}" ;;
            esac
        else
            # IP-only menu
            case $choice in
                1) check_health ;;
                2) show_features ;;
                3) simulate_failover ;;
                4) echo -e "${GREEN}Primary: $PRIMARY_URL${NC}" ;;
                5) echo -e "${GREEN}DR: $DR_URL${NC}" ;;
                6) echo -e "${GREEN}Demo completed!${NC}"; exit 0 ;;
                *) echo -e "${RED}Invalid option${NC}" ;;
            esac
        fi
        
        echo ""
        read -p "Press Enter to continue..."
        clear
    done
}

clear
main