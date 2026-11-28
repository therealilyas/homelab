output "talosconfig" {
  description = "talosctl client config. Write it with: terraform output -raw talosconfig > ~/.talos/config"
  value       = data.talos_client_configuration.this.talos_config
  sensitive   = true
}

output "kubeconfig" {
  description = "kubectl config. Write it with: terraform output -raw kubeconfig > ~/.kube/config"
  value       = talos_cluster_kubeconfig.this.kubeconfig_raw
  sensitive   = true
}

output "api_endpoint" {
  description = "Kubernetes API endpoint (VIP)."
  value       = "https://${var.vip}:6443"
}
