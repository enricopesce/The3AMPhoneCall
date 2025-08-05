# DNS Configuration Guide - Unique Names Instead of Public IPs

## 🌐 Overview

This guide shows how to configure DNS names for your healthcare monitoring application instead of using public IP addresses. This provides:

- **Professional URLs**: `http://healthcare-demo.example.com:5000` instead of `http://203.0.113.42:5000`
- **Easy to Remember**: Perfect for customer demonstrations
- **Failover Capability**: DNS can be updated for disaster recovery
- **SSL/TLS Ready**: Enables HTTPS certificates for secure access

---

## 🚀 Quick Setup

### **Option 1: Using OCI DNS (Recommended)**

1. **Configure DNS in `terraform.tfvars`:**
   ```hcl
   dns_zone_name     = "healthcare-demo.example.com"
   primary_subdomain = "primary" 
   dr_subdomain      = "dr"
   ```

2. **Deploy infrastructure:**
   ```bash
   ./deploy.sh
   ```

3. **Update your domain registrar** to use OCI nameservers (shown in output)

### **Option 2: IP-Only Mode**

1. **Leave DNS disabled in `terraform.tfvars`:**
   ```hcl
   dns_zone_name = ""  # Use IP addresses only
   ```

2. **Deploy infrastructure:**
   ```bash
   ./deploy.sh
   ```

3. **Access via IP addresses** (current behavior)

---

## 📋 Configuration Options

### **DNS Variables in `terraform.tfvars`**

```hcl
# DNS Configuration - Simple: OCI DNS or IP-only
dns_zone_name     = "healthcare-demo.example.com"  # Your domain (OCI DNS zone will be created)
primary_subdomain = "primary"                      # Creates primary.yourdomain.com
dr_subdomain      = "dr"                          # Creates dr.yourdomain.com

# Leave empty to disable DNS (use IPs only)
# dns_zone_name = ""
```

### **DNS Records Created**

When DNS is enabled, these records are automatically created:

| DNS Record | Points To | Purpose |
|------------|-----------|---------|
| `healthcare-demo.example.com` | Primary IP | Main application URL |
| `primary.healthcare-demo.example.com` | Primary IP | Primary region access |
| `dr.healthcare-demo.example.com` | DR IP | DR region access |

---

## 🎯 Usage Scenarios

### **Scenario 1: Professional Demo with OCI DNS**

**Configuration:**
```hcl
dns_zone_name = "healthcare-demo.mycompany.com"
```

**Result:**
- OCI creates the DNS zone automatically
- Main app: `http://healthcare-demo.mycompany.com:5000`
- Primary: `http://primary.healthcare-demo.mycompany.com:5000`
- DR: `http://dr.healthcare-demo.mycompany.com:5000`
- Configure your domain registrar with OCI nameservers

### **Scenario 2: Development/Testing (IP-Only)**

**Configuration:**
```hcl
dns_zone_name = ""  # Disable DNS
```

**Result:**
- Uses public IPs directly (current behavior)
- No DNS configuration needed
- Good for testing and development

---

## 🔧 Implementation Details

### **How It Works**

1. **Terraform Configuration:**
   - Creates OCI DNS zone when dns_zone_name is provided
   - Creates A records pointing to instance IPs
   - Updates all outputs to show DNS names

2. **Demo Script Enhancement:**
   - Detects if DNS is configured
   - Shows DNS information in demo
   - Provides both DNS names and IPs

3. **Simple Design:**
   - Works with OCI DNS or IP addresses only
   - No external DNS provider complexity
   - Maintains backward compatibility

### **DNS Resources Created**

```hcl
# DNS Zone - created when dns_zone_name is provided
resource "oci_dns_zone" "healthcare" {
  name      = var.dns_zone_name
  zone_type = "PRIMARY"
}

# DNS Records - automatically created in OCI DNS
resource "oci_dns_rrset" "primary" {
  domain = "${var.primary_subdomain}.${var.dns_zone_name}"
  rtype  = "A"
  items {
    rdata = module.primary_infrastructure.vm_public_ip
  }
}

resource "oci_dns_rrset" "dr" {
  domain = "${var.dr_subdomain}.${var.dns_zone_name}"
  rtype  = "A"
  items {
    rdata = module.dr_infrastructure[0].vm_public_ip
  }
}

resource "oci_dns_rrset" "main" {
  domain = var.dns_zone_name
  rtype  = "A"
  items {
    rdata = module.primary_infrastructure.vm_public_ip
  }
}
```

---

## 🚀 Deployment Process with DNS

### **Step 1: Configure DNS**
Edit `terraform.tfvars` with your DNS settings:
```hcl
dns_zone_name = "healthcare-demo.example.com"
```

### **Step 2: Deploy**
```bash
./deploy.sh
```

### **Step 3: Configure Domain Registrar**
Update your domain registrar to use the OCI nameservers shown in the output.

### **Step 4: Test**
```bash
./demo.sh
# Select option 7 to show DNS information
```

### **Step 5: Access Applications**
- **Main**: `http://yourdomain.com:5000`
- **Primary**: `http://primary.yourdomain.com:5000`  
- **DR**: `http://dr.yourdomain.com:5000`

---

## 🔍 Verification and Testing

### **Check DNS Resolution**
```bash
# Test DNS resolution
nslookup healthcare-demo.example.com
nslookup primary.healthcare-demo.example.com
nslookup dr.healthcare-demo.example.com

# Test HTTP access
curl -I http://healthcare-demo.example.com:5000/health
curl -I http://primary.healthcare-demo.example.com:5000/health
curl -I http://dr.healthcare-demo.example.com:5000/health
```

### **Demo Script DNS Information**
```bash
./demo.sh
# Select option 7: "Show DNS information"
```

This displays:
- DNS zone name
- All configured URLs
- DNS records created
- Nameservers (if using OCI DNS)

---

## 🆘 Troubleshooting

### **DNS Not Resolving**

1. Check nameservers: `terraform output dns_zone_nameservers`
2. Verify registrar configuration matches OCI nameservers
3. Wait for DNS propagation (up to 48 hours)
4. Test with: `nslookup yourdomain.com 8.8.8.8`

### **Application Not Accessible via DNS**

1. **Test IP access first:**
   ```bash
   curl http://<ip-address>:5000/health
   ```

2. **Check DNS resolution:**
   ```bash
   nslookup your-domain.com
   ```

3. **Verify port 5000 is accessible:**
   ```bash
   curl -I http://your-domain.com:5000
   ```

### **Mixed IP/DNS Output**

This is normal during transition. The system shows both:
- DNS names (when configured)
- IP addresses (for reference)

---

## 🔐 Next Steps: SSL/TLS Certificates

Once DNS is working, you can add SSL certificates:

1. **Get certificates** (Let's Encrypt, commercial, etc.)
2. **Configure HTTPS** on the application
3. **Update security groups** for port 443
4. **Use `https://` URLs** instead of `http://`

This enables professional `https://healthcare-demo.example.com` URLs.

---

## 💡 Best Practices

### **For Customer Demos**
- Use a subdomain of your company domain
- Keep DNS names short and memorable
- Test DNS resolution before the demo
- Have backup IP access ready

### **For Production**
- Consider HTTPS certificates for secure access
- Plan for disaster recovery DNS updates
- Monitor DNS resolution performance
- Set appropriate TTL values (300-3600 seconds)

### **For Development**
- Use IP addresses for quick testing
- Enable DNS only when needed for demos
- OCI DNS is perfect for temporary setups

---

**🎯 Result: Professional, memorable URLs like `http://healthcare-demo.yourcompany.com:5000` instead of `http://203.0.113.42:5000`**