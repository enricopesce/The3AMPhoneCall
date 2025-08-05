variable "compartment_ocid" {
  description = "The OCID of the compartment"
  type        = string
}

variable "primary_region" {
  description = "The primary OCI region"
  type        = string
  default     = "eu-milan-1"
}

variable "dr_region" {
  description = "The DR OCI region"
  type        = string
  default     = "eu-frankfurt-1"
}

variable "instance_shape" {
  description = "The shape of the instance"
  type        = string
  default     = "VM.Standard.E4.Flex"
}

variable "instance_ocpus" {
  description = "The number of OCPUs for flexible shapes"
  type        = number
  default     = 1
}

variable "instance_memory_gb" {
  description = "The amount of memory in GB for flexible shapes"
  type        = number
  default     = 6
}

variable "ssh_public_key_path" {
  description = "The path to the SSH public key"
  type        = string
  default     = "./id_rsa.pub"
}

variable "enable_dr" {
  description = "Enable disaster recovery setup"
  type        = bool
  default     = true
}

variable "dns_zone_name" {
  description = "DNS zone name for the healthcare application (e.g., healthcare-demo.com). Leave empty to use IP addresses only."
  type        = string
  default     = ""
}

variable "primary_subdomain" {
  description = "Subdomain for primary region"
  type        = string
  default     = "primary"
}

variable "dr_subdomain" {
  description = "Subdomain for DR region"
  type        = string
  default     = "dr"
}