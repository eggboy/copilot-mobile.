# --- Required ---

variable "location" {
  type        = string
  description = "Azure region for all resources (e.g., eastus, westeurope)."
}

variable "ssh_public_key_path" {
  type        = string
  default     = "~/.ssh/copilot-ssh.pub"
  description = "Path to the SSH public key file for VM authentication."
}

variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

# --- Optional ---

variable "admin_username" {
  type        = string
  default     = "dev"
  description = "Admin username for the VM."
}

variable "allowed_source_ips" {
  type        = list(string)
  default     = ["0.0.0.0/0"]
  nullable    = false
  description = "Source IP addresses or CIDR ranges allowed for SSH and Mosh. Restrict to your IP for better security."
}

variable "resource_group_name" {
  type        = string
  default     = "rg-copilot-mobile"
  description = "Name of the resource group."
}

variable "ssh_port" {
  type        = number
  default     = 9898
  description = "SSH port number for the VM."
}

variable "tags" {
  type        = map(string)
  default     = {}
  nullable    = false
  description = "Tags to apply to all resources."
}

variable "vm_name" {
  type        = string
  default     = "vm-copilot"
  description = "Name of the virtual machine."
}

variable "vm_size" {
  type        = string
  default     = "Standard_B2als_v2"
  description = "Azure VM size. B2als_v2 (2 vCPU, 4 GB RAM, ~$24/mo) is recommended."
}

variable "zone" {
  type        = string
  default     = null
  description = "Availability zone for the VM (1, 2, or 3). Leave null to let Azure decide."
}
