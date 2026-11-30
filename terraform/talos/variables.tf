variable "node_name" {
  description = "Proxmox node name."
  type        = string
  default     = "pve"
}

variable "talos_version" {
  description = "Talos Linux version installed on the nodes."
  type        = string
  default     = "v1.14.7"
}

variable "config_contract" {
  description = "Talos machine-config contract (v1.13 = classic v1alpha1 fields). See ADR-0002."
  type        = string
  default     = "v1.13"
}

variable "cluster_name" {
  type    = string
  default = "homelab"
}

variable "vip" {
  description = "Floating IP for the Kubernetes API, held by a control-plane node."
  type        = string
  default     = "192.168.1.200"
}

variable "gateway" {
  type    = string
  default = "192.168.1.1"
}

variable "nameservers" {
  type    = list(string)
  default = ["1.1.1.1", "9.9.9.9"]
}

# 16 GB host: 1 control plane + 2 workers. With 32 GB, add talos-cp-2/3 here (HA).
variable "nodes" {
  type = map(object({
    vm_id     = number
    ip        = string
    role      = string # controlplane | worker
    cores     = number
    memory_mb = number
    disk_gb   = number
  }))
  default = {
    "talos-cp-1" = { vm_id = 201, ip = "192.168.1.201", role = "controlplane", cores = 2, memory_mb = 3584, disk_gb = 20 }
    "talos-w-1"  = { vm_id = 211, ip = "192.168.1.211", role = "worker", cores = 2, memory_mb = 3584, disk_gb = 40 }
    "talos-w-2"  = { vm_id = 212, ip = "192.168.1.212", role = "worker", cores = 2, memory_mb = 3072, disk_gb = 40 }
  }

  validation {
    condition     = alltrue([for n in values(var.nodes) : contains(["controlplane", "worker"], n.role)])
    error_message = "role must be controlplane or worker."
  }
}
