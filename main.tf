# -----------------------------
# RESOURCE GROUP
# -----------------------------
resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
}

# -----------------------------
# NETWORKING
# -----------------------------
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-prod"
  address_space       = ["10.0.0.0/16"]
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "subnet" {
  name                 = "subnet-prod"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# -----------------------------
# SERVER DEFINITIONS (IMPORTANT)
# -----------------------------
locals {
  windows_servers = {
    server1 = "Standard_B2s"
    server2 = "Standard_D4s_v5"
    server3 = "Standard_DC8s_v3"
    server4 = "Standard_D4s_v5"
    server5 = "Standard_DC4s_v3"
    server6 = "Standard_DC4s_v3"
    server7 = "Standard_DC4s_v3"
    server8 = "Standard_D2s_v5"
  }

  linux_servers = {
    server9  = "Standard_D2ls_v5"
    server10 = "Standard_D2ls_v5"
    fw       = "Standard_DC4s_v3"
  }

  all_servers = merge(local.windows_servers, local.linux_servers)
}

# -----------------------------
# NETWORK INTERFACES
# -----------------------------
resource "azurerm_network_interface" "nic" {
  for_each = local.all_servers

  name                = "nic-${each.key}"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
  }
}

# -----------------------------
# WINDOWS VMs
# -----------------------------
resource "azurerm_windows_virtual_machine" "windows_vm" {
  for_each = local.windows_servers

  name                = each.key
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  size                = each.value
  admin_username      = var.admin_username
  admin_password      = var.admin_password

  network_interface_ids = [
    azurerm_network_interface.nic[each.key].id
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 128
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2019-datacenter-gensecond"
    version   = "latest"
  }
}

# -----------------------------
# LINUX VMs
# -----------------------------
resource "azurerm_linux_virtual_machine" "linux_vm" {
  for_each = local.linux_servers

  name                = each.key
  location            = var.location
  resource_group_name = azurerm_resource_group.rg.name
  size                = each.value
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  disable_password_authentication = false

  network_interface_ids = [
    azurerm_network_interface.nic[each.key].id
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 64
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }
}

# -----------------------------
# MANAGED DATA DISKS
# -----------------------------
resource "azurerm_managed_disk" "data_disks" {
  for_each = {
    s3_d1 = 128
    s3_d2 = 256
    s3_d3 = 512
    s2_d1 = 512
    s5_d1 = 512
    s6_d1 = 256
    s7_d1 = 1024
    s8_d1 = 64
    s9_d1 = 128
    fw_d1 = 256
  }

  name                 = "disk-${each.key}"
  location             = var.location
  resource_group_name  = azurerm_resource_group.rg.name
  storage_account_type = "StandardSSD_LRS"
  disk_size_gb         = each.value
  create_option        = "Empty"
}

# -----------------------------
# DISK ATTACHMENT (EXAMPLE)
# -----------------------------
resource "azurerm_virtual_machine_data_disk_attachment" "attach_s3_d1" {
  managed_disk_id    = azurerm_managed_disk.data_disks["s3_d1"].id
  virtual_machine_id = azurerm_windows_virtual_machine.windows_vm["server3"].id
  lun                = 0
  caching            = "ReadWrite"
}
