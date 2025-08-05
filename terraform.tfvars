compartment_ocid = "ocid1.compartment.oc1..aaaaaaaawdnpqa74qyku5mzjk3httbooikrw67cbutdsohf2ljxkdyjvbala"

# Regions
primary_region = "eu-milan-1"
dr_region      = "eu-frankfurt-1"
enable_dr      = true

# DNS Configuration (optional - leave dns_zone_name empty to use IPs only)
dns_zone_name    = ""                 # Use IP addresses only for testing
primary_subdomain = "primary"         # Creates primary.your-domain.com
dr_subdomain     = "dr"               # Creates dr.your-domain.com

# Instance Configuration
instance_shape     = "VM.Standard.E4.Flex"
instance_ocpus     = 1
instance_memory_gb = 6

# SSH Key
ssh_public_key_path = "./id_rsa.pub"