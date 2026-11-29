resource "proxmox_virtual_environment_vm" "node" {
  for_each = var.nodes

  name        = each.key
  description = "Managed by Terraform - Talos ${var.talos_version} ${each.value.role}"
  tags        = ["terraform", "talos", "k8s", each.value.role]
  node_name   = var.node_name
  vm_id       = each.value.vm_id

  machine         = "q35"
  scsi_hardware   = "virtio-scsi-single"
  boot_order      = ["scsi0", "ide2"]
  on_boot         = true
  stop_on_destroy = true

  cpu {
    cores = each.value.cores
    type  = "host"
  }

  memory {
    dedicated = each.value.memory_mb
  }

  agent {
    enabled = true
  }

  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0"
    size         = each.value.disk_gb
    discard      = "on"
    ssd          = true
    iothread     = true
    file_format  = "raw"
  }

  cdrom {
    interface = "ide2"
    file_id   = proxmox_download_file.talos_iso.id
  }

  network_device {
    bridge = "vmbr0"
  }

  operating_system {
    type = "l26"
  }

  # Talos "nocloud" reads its network config from this drive (static IP even in maintenance mode).
  initialization {
    datastore_id = "local-lvm"
    interface    = "ide0"
    ip_config {
      ipv4 {
        address = "${each.value.ip}/24"
        gateway = var.gateway
      }
    }
    dns {
      servers = var.nameservers
    }
  }
}
