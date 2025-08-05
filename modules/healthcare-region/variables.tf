variable "compartment_ocid" {
  description = "The OCID of the compartment"
  type        = string
}

variable "region" {
  description = "The OCI region"
  type        = string
}

variable "instance_shape" {
  description = "The shape of the instance"
  type        = string
}

variable "instance_ocpus" {
  description = "The number of OCPUs for flexible shapes"
  type        = number
}

variable "instance_memory_gb" {
  description = "The amount of memory in GB for flexible shapes"
  type        = number
}

variable "ssh_public_key_path" {
  description = "The path to the SSH public key"
  type        = string
}

variable "environment_suffix" {
  description = "Environment suffix (primary/dr)"
  type        = string
}