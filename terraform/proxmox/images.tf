# Cloud images are downloaded by Proxmox itself (download-url API),
# so no manual `wget` on the host and the image source is version-controlled.
resource "proxmox_download_file" "debian13" {
  node_name    = var.node_name
  datastore_id = var.image_datastore
  content_type = "import"

  url       = "https://cloud.debian.org/images/cloud/trixie/latest/debian-13-genericcloud-amd64.qcow2"
  file_name = "debian-13-genericcloud-amd64.qcow2"

  # Re-download only if the upstream file changes.
  overwrite = true
}
