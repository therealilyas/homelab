variable "node_name" {
  description = "Proxmox node name."
  type        = string
  default     = "pve"
}

variable "talos_version" {
  description = "Talos Linux version."
  type        = string
  default     = "v1.14.4"
}

variable "config_contract" {
  description = "Talos machine config contract used to generate configs."
  type        = string
  default     = "v1.13"
}

variable "cluster_name" {
  description = "Kubernetes cluster name."
  type        = string
  default     = "homelab"
}

variable "vip" {
  description = "Floating virtual IP for the Kubernetes API (held by one control plane at a time)."
  type        = string
  default     = "192.168.1.200"
}

variable "gateway" {
  description = "Default gateway of the LAN."
  type        = string
  default     = "192.168.1.1"
}

variable "nameservers" {
  description = "DNS servers for the nodes."
  type        = list(string)
  default     = ["1.1.1.1", "9.9.9.9"]
}

variable "nodes" {
  description = "Control plane nodes (workloads are also scheduled on them)."
  type = map(object({
    vm_id = number
    ip    = string
  }))
  default = {
    "talos-1" = { vm_id = 201, ip = "192.168.1.201" }
    "talos-2" = { vm_id = 202, ip = "192.168.1.202" }
    "talos-3" = { vm_id = 203, ip = "192.168.1.203" }
  }
}

variable "node_cpu" {
  description = "vCPUs per node."
  type        = number
  default     = 2
}

variable "node_memory_mb" {
  description = "RAM per node in MB."
  type        = number
  default     = 3584
}

variable "node_disk_gb" {
  description = "System disk size per node in GB."
  type        = number
  default     = 20
}
