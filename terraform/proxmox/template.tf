# Golden template: every Debian VM in the lab is cloned from this.
# Clones are fast (linked/full clone), consistent, and fully reproducible.
resource "proxmox_virtual_environment_vm" "debian13_template" {
  name        = "tpl-debian13"
  description = "Managed by Terraform - Debian 13 cloud-init golden template"
  tags        = ["terraform", "template", "debian"]

  node_name = var.node_name
  vm_id     = 9000
  template  = true
  started   = false

  machine       = "q35"
  bios          = "ovmf"
  scsi_hardware = "virtio-scsi-single"

  cpu {
    cores = 2
    type  = "host"
  }

  memory {
    dedicated = 1024
  }

  efi_disk {
    datastore_id = var.vm_datastore
    type         = "4m"
  }

  disk {
    datastore_id = var.vm_datastore
    import_from  = proxmox_download_file.debian13.id
    interface    = "scsi0"
    size         = 10
    discard      = "on"
    ssd          = true
    iothread     = true
  }

  network_device {
    bridge = var.bridge
  }

  operating_system {
    type = "l26"
  }

  # Debian cloud images log to the serial console.
  serial_device {}

  vga {
    type = "serial0"
  }

  # The genericcloud image does not ship qemu-guest-agent.
  # Clones will install it via cloud-init and enable the agent there.
  agent {
    enabled = false
  }

  initialization {
    datastore_id = var.vm_datastore

    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }

    user_account {
      username = var.ci_user
      keys     = [trimspace(file(pathexpand(var.ssh_public_key_path)))]
    }
  }
}
