output "vm_public_ip" {
  description = "The public IP address of the healthcare demo VM"
  value       = oci_core_instance.healthcare_vm.public_ip
}

output "vm_private_ip" {
  description = "The private IP address of the healthcare demo VM"
  value       = oci_core_instance.healthcare_vm.private_ip
}

output "application_url" {
  description = "The URL to access the healthcare application"
  value       = "http://${oci_core_instance.healthcare_vm.public_ip}:5000"
}

output "ssh_command" {
  description = "Command to SSH into the VM"
  value       = "ssh opc@${oci_core_instance.healthcare_vm.public_ip}"
}

