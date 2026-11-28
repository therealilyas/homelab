variable "node_name" {
  description = "Proxmox node name."
  type        = string
  default     = "pve"
}

variable "image_datastore" {
  description = "Datastore for downloaded cloud images (file-based storage)."
  type        = string
  default     = "local"
}

variable "vm_datastore" {
  description = "Datastore for VM disks (block storage)."
  type        = string
  default     = "local-lvm"
}

variable "bridge" {
  description = "Network bridge for VMs."
  type        = string
  default     = "vmbr0"
}

variable "ci_user" {
  description = "Default admin user injected by cloud-init."
  type        = string
  default     = "ilyas"
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key injected by cloud-init."
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}
