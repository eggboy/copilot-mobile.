output "mosh_command" {
  description = "Mosh command to connect to the VM (use from Termius or terminal)."
  value       = "mosh --ssh='ssh -p ${var.ssh_port}' ${var.admin_username}@${azurerm_public_ip.vm.ip_address}"
}

output "public_ip_address" {
  description = "Public IP address of the VM."
  value       = azurerm_public_ip.vm.ip_address
}

output "ssh_command" {
  description = "SSH command to connect to the VM."
  value       = "ssh -p ${var.ssh_port} ${var.admin_username}@${azurerm_public_ip.vm.ip_address}"
}

output "vm_resource_id" {
  description = "Resource ID of the virtual machine."
  value       = module.vm.resource_id
}
