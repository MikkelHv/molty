# Linux Virtual Machine
resource "azurerm_linux_virtual_machine" "vm" {
  name                = local.vm_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  size                = var.vm_size
  admin_username      = var.admin_username

  network_interface_ids = [
    azurerm_network_interface.nic.id,
  ]

  # SSH key authentication (no passwords)
  disable_password_authentication = true

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.admin_ssh_public_key
  }

  # OS Disk configuration
  os_disk {
    name                 = "osdisk-${var.project}"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"  # Standard HDD for cost savings
    disk_size_gb         = var.os_disk_size_gb
  }

  # Ubuntu 22.04 LTS
  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # System-Assigned Managed Identity
  identity {
    type = "SystemAssigned"
  }

  # Boot diagnostics (optional, uses managed storage)
  boot_diagnostics {}

  tags = local.common_tags
}

# Auto-shutdown schedule (for cost savings)
resource "azurerm_dev_test_global_vm_shutdown_schedule" "shutdown" {
  count = var.enable_auto_shutdown ? 1 : 0

  virtual_machine_id = azurerm_linux_virtual_machine.vm.id
  location           = azurerm_resource_group.rg.location
  enabled            = true

  daily_recurrence_time = var.auto_shutdown_time
  timezone              = var.auto_shutdown_timezone

  notification_settings {
    enabled = false
  }

  tags = local.common_tags
}
