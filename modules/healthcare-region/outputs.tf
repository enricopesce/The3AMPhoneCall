output "vm_public_ip" {
  description = "The public IP address of the healthcare VM"
  value       = oci_core_instance.healthcare_vm.public_ip
}

output "vm_id" {
  description = "The OCID of the healthcare VM"
  value       = oci_core_instance.healthcare_vm.id
}

output "vcn_id" {
  description = "The OCID of the VCN"
  value       = oci_core_vcn.healthcare_vcn.id
}

output "subnet_id" {
  description = "The OCID of the subnet"
  value       = oci_core_subnet.healthcare_subnet.id
}

output "application_url" {
  description = "The URL to access the healthcare application"
  value       = "http://${oci_core_instance.healthcare_vm.public_ip}:5000"
}

output "ssh_command" {
  description = "Command to SSH into the VM"
  value       = "ssh opc@${oci_core_instance.healthcare_vm.public_ip}"
}