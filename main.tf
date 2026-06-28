resource "azurerm_resource_group" "this" {
  location = var.location
  name     = var.resource_group_name

  tags = local.default_tags
}

# --- Networking ---

resource "azurerm_virtual_network" "this" {
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.this.location
  name                = "vnet-${var.vm_name}"
  resource_group_name = azurerm_resource_group.this.name

  tags = local.default_tags
}

resource "azurerm_subnet" "vm" {
  address_prefixes     = ["10.0.1.0/24"]
  name                 = "snet-vm"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
}

resource "azurerm_network_security_group" "vm" {
  location            = azurerm_resource_group.this.location
  name                = "nsg-${var.vm_name}"
  resource_group_name = azurerm_resource_group.this.name

  tags = local.default_tags
}

resource "azurerm_network_security_rule" "ssh" {
  access                      = "Allow"
  destination_address_prefix  = "*"
  destination_port_range      = tostring(var.ssh_port)
  direction                   = "Inbound"
  name                        = "AllowSSH"
  network_security_group_name = azurerm_network_security_group.vm.name
  priority                    = 100
  protocol                    = "Tcp"
  resource_group_name         = azurerm_resource_group.this.name
  source_address_prefixes     = var.allowed_source_ips
  source_port_range           = "*"
}

resource "azurerm_network_security_rule" "mosh" {
  access                      = "Allow"
  destination_address_prefix  = "*"
  destination_port_range      = "60000-60010"
  direction                   = "Inbound"
  name                        = "AllowMosh"
  network_security_group_name = azurerm_network_security_group.vm.name
  priority                    = 110
  protocol                    = "Udp"
  resource_group_name         = azurerm_resource_group.this.name
  source_address_prefixes     = var.allowed_source_ips
  source_port_range           = "*"
}

resource "azurerm_subnet_network_security_group_association" "vm" {
  network_security_group_id = azurerm_network_security_group.vm.id
  subnet_id                 = azurerm_subnet.vm.id
}

resource "azurerm_public_ip" "vm" {
  allocation_method   = "Static"
  location            = azurerm_resource_group.this.location
  name                = "pip-${var.vm_name}"
  resource_group_name = azurerm_resource_group.this.name
  sku                 = "Standard"

  tags = local.default_tags
}

# --- Virtual Machine (AVM) ---

module "vm" {
  source  = "Azure/avm-res-compute-virtualmachine/azurerm"
  version = "0.20.0"

  custom_data                = base64encode(local.cloud_init)
  encryption_at_host_enabled = false
  enable_telemetry           = false
  location                   = azurerm_resource_group.this.location
  name                       = var.vm_name
  os_type                    = "Linux"
  resource_group_name        = azurerm_resource_group.this.name
  sku_size                   = var.vm_size
  zone                       = var.zone

  account_credentials = {
    admin_credentials = {
      generate_admin_password_or_ssh_key = false
      ssh_keys                           = [local.ssh_public_key]
      username                           = var.admin_username
    }
  }

  network_interfaces = {
    primary = {
      name = "nic-${var.vm_name}"
      ip_configurations = {
        primary = {
          name                          = "ipconfig-primary"
          private_ip_subnet_resource_id = azurerm_subnet.vm.id
          public_ip_address_resource_id = azurerm_public_ip.vm.id
        }
      }
    }
  }

  os_disk = {
    caching              = "ReadWrite"
    disk_size_gb         = 128
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference = {
    offer     = "ubuntu-24_04-lts"
    publisher = "Canonical"
    sku       = "server"
    version   = "latest"
  }

  tags = merge(local.default_tags, {
    CostControl = "Ignore"
  })

  depends_on = [azurerm_subnet_network_security_group_association.vm]
}
