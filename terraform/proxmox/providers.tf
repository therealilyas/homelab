# Credentials are NEVER stored in code or tfvars.
# The provider reads them from environment variables (loaded by direnv from .envrc):
#   PROXMOX_VE_ENDPOINT   = "https://192.168.1.107:8006/"
#   PROXMOX_VE_API_TOKEN  = "terraform@pve!iac=<secret>"
provider "proxmox" {
  # Proxmox uses a self-signed certificate for now.
  # TODO(phase-6): issue a trusted cert (ACME via Cloudflare DNS) and set insecure = false.
  insecure = true
}
