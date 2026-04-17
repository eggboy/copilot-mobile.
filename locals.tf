locals {
  cloud_init = templatefile("${path.module}/cloud-init.yaml.tftpl", {
    admin_username = var.admin_username
    ssh_port       = var.ssh_port
  })

  default_tags = merge(var.tags, {
    managed_by = "terraform"
    purpose    = "copilot-mobile"
  })

  ssh_public_key = file(pathexpand(var.ssh_public_key_path))
}
