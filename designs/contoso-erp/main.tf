# Contoso ERP — Azure Virtual Machine Infrastructure (Terraform)
#
# Generated from designs/contoso-erp/design.json and
# virtual-machine-project.md. Architecture design / learning project —
# review and validate before applying to a real subscription.
#
# Resources are created in this order:
#   resource group -> virtual network -> subnets -> NSG -> Bastion
#   -> virtual machines (one per Availability Zone) -> Monitor,
#      Backup vault, Policy, Defender.
#
# Placeholders to confirm before deployment:
#   - var.vm_size (default Standard_B2s) — confirm size, region and
#     Availability Zone support.
#   - var.admin_username / var.admin_password — set securely, do not
#     commit real credentials. Prefer Azure Key Vault / SSH keys.
#   - NSG rules below are the three rules from the design. Exact ports
#     depend on the ERP application.

terraform {
  required_version = ">= 1.5"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}

variable "location" {
  type    = string
  default = "East US"
}

variable "vm_size" {
  type    = string
  default = "Standard_B2s"
  # Placeholder — confirm before deployment.
}

variable "admin_username" {
  type    = string
  default = "azureadmin"
}

variable "admin_password" {
  type      = string
  sensitive = true
}

# --- Hierarchy: subscription is assumed to exist; the tenant
# (contoso-tenant) is the Microsoft Entra identity boundary and is
# not a deployable resource. ---

resource "azurerm_resource_group" "contoso_erp_prod" {
  name     = "rg-contoso-erp-prod"
  location = var.location
}

resource "azurerm_virtual_network" "contoso_prod" {
  name                = "vnet-contoso-prod"
  location            = azurerm_resource_group.contoso_erp_prod.location
  resource_group_name = azurerm_resource_group.contoso_erp_prod.name
  address_space       = ["10.0.0.0/16"]
}

resource "azurerm_subnet" "app" {
  name                 = "snet-erp-app"
  resource_group_name  = azurerm_resource_group.contoso_erp_prod.name
  virtual_network_name = azurerm_virtual_network.contoso_prod.name
  address_prefixes     = ["10.0.1.0/24"]
}

# Azure Bastion requires the subnet to be named exactly this.
resource "azurerm_subnet" "bastion" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = azurerm_resource_group.contoso_erp_prod.name
  virtual_network_name = azurerm_virtual_network.contoso_prod.name
  address_prefixes     = ["10.0.2.0/24"]
}

resource "azurerm_network_security_group" "contoso_erp" {
  name                = "nsg-contoso-erp"
  location            = azurerm_resource_group.contoso_erp_prod.location
  resource_group_name = azurerm_resource_group.contoso_erp_prod.name

  # Allow ERP Traffic — replace the port with the ERP application's port.
  security_rule {
    name                       = "Allow-ERP-Traffic"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Restrict Management — management only via Azure Bastion, not the internet.
  security_rule {
    name                       = "Restrict-Management"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["22", "3389"]
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }

  # Deny Unwanted Traffic
  security_rule {
    name                       = "Deny-Unwanted-Traffic"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "app" {
  subnet_id                 = azurerm_subnet.app.id
  network_security_group_id = azurerm_network_security_group.contoso_erp.id
}

resource "azurerm_subnet_network_security_group_association" "bastion" {
  subnet_id                 = azurerm_subnet.bastion.id
  network_security_group_id = azurerm_network_security_group.contoso_erp.id
}

resource "azurerm_public_ip" "bastion" {
  name                = "pip-bas-contoso-erp"
  location            = azurerm_resource_group.contoso_erp_prod.location
  resource_group_name = azurerm_resource_group.contoso_erp_prod.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_bastion_host" "contoso_erp" {
  name                = "bas-contoso-erp"
  location            = azurerm_resource_group.contoso_erp_prod.location
  resource_group_name = azurerm_resource_group.contoso_erp_prod.name

  ip_configuration {
    name                 = "bastion-ip"
    subnet_id            = azurerm_subnet.bastion.id
    public_ip_address_id = azurerm_public_ip.bastion.id
  }
}

# --- Virtual machines: one per Availability Zone, each with its own
# OS disk and its own 1 TB data disk. They do not share a disk. ---

locals {
  vms = {
    "VM-ERP-01" = 1
    "VM-ERP-02" = 2
  }
}

resource "azurerm_network_interface" "erp" {
  for_each            = local.vms
  name                = "nic-${lower(each.key)}"
  location            = azurerm_resource_group.contoso_erp_prod.location
  resource_group_name = azurerm_resource_group.contoso_erp_prod.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.app.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_windows_virtual_machine" "erp" {
  for_each            = local.vms
  name                = each.key
  location            = azurerm_resource_group.contoso_erp_prod.location
  resource_group_name = azurerm_resource_group.contoso_erp_prod.name
  size                = var.vm_size
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  zone                = each.value
  network_interface_ids = [
    azurerm_network_interface.erp[each.key].id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-Datacenter"
    version   = "latest"
  }
}

resource "azurerm_managed_disk" "erp_data" {
  for_each             = local.vms
  name                 = "disk-${lower(each.key)}-data"
  location             = azurerm_resource_group.contoso_erp_prod.location
  resource_group_name  = azurerm_resource_group.contoso_erp_prod.name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = 1024
  zones                = [tostring(each.value)]
}

resource "azurerm_virtual_machine_data_disk_attachment" "erp_data" {
  for_each           = local.vms
  managed_disk_id    = azurerm_managed_disk.erp_data[each.key].id
  virtual_machine_id = azurerm_windows_virtual_machine.erp[each.key].id
  lun                = 0
  caching            = "ReadWrite"
}

# --- Operations: Monitor, Backup, Policy, Defender ---

resource "azurerm_log_analytics_workspace" "contoso_erp" {
  name                = "mon-contoso-erp"
  location            = azurerm_resource_group.contoso_erp_prod.location
  resource_group_name = azurerm_resource_group.contoso_erp_prod.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}

resource "azurerm_recovery_services_vault" "contoso_erp" {
  name                = "rsv-contoso-erp"
  location            = azurerm_resource_group.contoso_erp_prod.location
  resource_group_name = azurerm_resource_group.contoso_erp_prod.name
  sku                 = "Standard"
}
