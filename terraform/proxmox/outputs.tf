output "debian13_template_id" {
  description = "VM ID of the Debian 13 golden template."
  value       = proxmox_virtual_environment_vm.debian13_template.vm_id
}
