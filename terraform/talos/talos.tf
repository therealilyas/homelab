# Root of trust for the cluster (CA, keys, tokens). It lives in Terraform state,
# so the state file itself is now a secret. See ADR-0002.
resource "talos_machine_secrets" "this" {
  talos_version = var.talos_version
}

locals {
  first_node = values(var.nodes)[0].ip
  node_ips   = [for n in values(var.nodes) : n.ip]
}

data "talos_machine_configuration" "controlplane" {
  cluster_name     = var.cluster_name
  cluster_endpoint = "https://${var.vip}:6443"
  machine_type     = "controlplane"
  machine_secrets  = talos_machine_secrets.this.machine_secrets
  # Nodes run Talos v1.14, but the config is generated with the v1.13 contract
  # (classic v1alpha1 fields, still accepted by 1.14).
  # TODO: migrate patches to v1.14 documents (UnattendedInstallConfig, KubeNetworkConfig, ...).
  talos_version = var.config_contract

  config_patches = [
    yamlencode({
      machine = {
        install = {
          disk = "/dev/sda"
          # Factory installer keeps the qemu-guest-agent extension after install.
          image = data.talos_image_factory_urls.this.urls.installer
        }
      }
      cluster = {
        # 3 small nodes: run workloads on the control plane too.
        allowSchedulingOnControlPlanes = true
        # Cilium replaces both the default CNI and kube-proxy (eBPF).
        network = {
          cni = { name = "none" }
        }
        proxy = {
          disabled = true
        }
      }
    })
  ]
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  endpoints            = local.node_ips
  nodes                = local.node_ips
}

resource "talos_machine_configuration_apply" "node" {
  for_each = var.nodes

  client_configuration        = talos_machine_secrets.this.client_configuration
  machine_configuration_input = data.talos_machine_configuration.controlplane.machine_configuration
  node                        = each.value.ip

  # Per-node identity: hostname, static IP, and the shared API VIP.
  config_patches = [
    yamlencode({
      machine = {
        network = {
          nameservers = var.nameservers
          interfaces = [{
            deviceSelector = { physical = true }
            dhcp           = false
            addresses      = ["${each.value.ip}/24"]
            routes         = [{ network = "0.0.0.0/0", gateway = var.gateway }]
            vip            = { ip = var.vip }
          }]
        }
      }
    }),
    # Since Talos 1.12 the hostname lives in its own HostnameConfig document.
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "HostnameConfig"
      auto       = "off"
      hostname   = each.key
    })
  ]

  depends_on = [proxmox_virtual_environment_vm.node]
}

# etcd is bootstrapped exactly once, on one node. The others join it.
resource "talos_machine_bootstrap" "this" {
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = local.first_node

  depends_on = [talos_machine_configuration_apply.node]
}

resource "talos_cluster_kubeconfig" "this" {
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = local.first_node

  depends_on = [talos_machine_bootstrap.this]
}
