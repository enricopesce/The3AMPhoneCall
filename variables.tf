variable "compartment_ocid" {
  description = "The OCID of the compartment"
  type        = string
}

variable "region" {
  description = "The OCI region"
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
  default     = "~/.ssh/id_rsa.pub"
}