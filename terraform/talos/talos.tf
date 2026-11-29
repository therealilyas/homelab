resource "talos_machine_secrets" "this" {
  talos_version = var.talos_version
}

locals {
  cp_ips    = [for n in values(var.nodes) : n.ip if n.role == "controlplane"]
  all_ips   = [for n in values(var.nodes) : n.ip]
  first_cp  = local.cp_ips[0]
  installer = data.talos_image_factory_urls.this.urls.installer
}

data "talos_machine_configuration" "this" {
  for_each = toset(["controlplane", "worker"])

  cluster_name     = var.cluster_name
  cluster_endpoint = "https://${var.vip}:6443"
  machine_type     = each.key
  machine_secrets  = talos_machine_secrets.this.machine_secrets
  talos_version    = var.config_contract

  config_patches = [
    yamlencode({
      machine = {
        install = {
          disk  = "/dev/sda"
          image = local.installer # keeps the qemu-guest-agent extension after install
        }
      }
      cluster = {
        network = { cni = { name = "none" } } # Cilium
        proxy   = { disabled = true }         # Cilium kube-proxy replacement
      }
    })
  ]
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  endpoints            = local.cp_ips
  nodes                = local.all_ips
}

resource "talos_machine_configuration_apply" "node" {
  for_each = var.nodes

  client_configuration        = talos_machine_secrets.this.client_configuration
  machine_configuration_input = data.talos_machine_configuration.this[each.value.role].machine_configuration
  node                        = each.value.ip

  config_patches = concat(
    [
      yamlencode({
        machine = {
          network = {
            nameservers = var.nameservers
            interfaces = [merge(
              {
                deviceSelector = { physical = true }
                dhcp           = false
                addresses      = ["${each.value.ip}/24"]
                routes         = [{ network = "0.0.0.0/0", gateway = var.gateway }]
              },
              each.value.role == "controlplane" ? { vip = { ip = var.vip } } : {}
            )]
          }
        }
      }),
      # Since Talos 1.12 the hostname lives in its own document.
      yamlencode({
        apiVersion = "v1alpha1"
        kind       = "HostnameConfig"
        auto       = "off"
        hostname   = each.key
      }),
    ],
    # Workers host persistent volumes (local-path-provisioner).
    each.value.role == "worker" ? [yamlencode({
      machine = {
        kubelet = {
          extraMounts = [{
            destination = "/var/local-path-provisioner"
            type        = "bind"
            source      = "/var/local-path-provisioner"
            options     = ["bind", "rshared", "rw"]
          }]
        }
      }
    })] : []
  )

  depends_on = [proxmox_virtual_environment_vm.node]
}

resource "talos_machine_bootstrap" "this" {
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = local.first_cp
  depends_on           = [talos_machine_configuration_apply.node]
}

resource "talos_cluster_kubeconfig" "this" {
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = local.first_cp
  depends_on           = [talos_machine_bootstrap.this]
}
