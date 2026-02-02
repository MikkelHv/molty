# Azure Automation Account for VM start/stop schedules
resource "azurerm_automation_account" "automation" {
  name                = "aa-${var.project}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku_name            = "Basic"

  tags = local.common_tags
}

# Runbook for stopping VM
resource "azurerm_automation_runbook" "stop_vm" {
  name                    = "Stop-MoltbotVM"
  location                = azurerm_resource_group.rg.location
  resource_group_name     = azurerm_resource_group.rg.name
  automation_account_name = azurerm_automation_account.automation.name
  log_verbose             = false
  log_progress            = false
  runbook_type            = "PowerShell"

  content = <<-SCRIPT
    param(
        [string]$ResourceGroupName = "${azurerm_resource_group.rg.name}",
        [string]$VMName = "${local.vm_name}"
    )

    # Connect using Managed Identity
    Connect-AzAccount -Identity

    # Stop (deallocate) the VM
    Write-Output "Stopping VM: $VMName in resource group: $ResourceGroupName"
    Stop-AzVM -ResourceGroupName $ResourceGroupName -Name $VMName -Force
    Write-Output "VM stopped successfully"
  SCRIPT

  tags = local.common_tags
}

# Runbook for starting VM
resource "azurerm_automation_runbook" "start_vm" {
  name                    = "Start-MoltbotVM"
  location                = azurerm_resource_group.rg.location
  resource_group_name     = azurerm_resource_group.rg.name
  automation_account_name = azurerm_automation_account.automation.name
  log_verbose             = false
  log_progress            = false
  runbook_type            = "PowerShell"

  content = <<-SCRIPT
    param(
        [string]$ResourceGroupName = "${azurerm_resource_group.rg.name}",
        [string]$VMName = "${local.vm_name}"
    )

    # Connect using Managed Identity
    Connect-AzAccount -Identity

    # Start the VM
    Write-Output "Starting VM: $VMName in resource group: $ResourceGroupName"
    Start-AzVM -ResourceGroupName $ResourceGroupName -Name $VMName
    Write-Output "VM started successfully"
  SCRIPT

  tags = local.common_tags
}

# Enable Managed Identity for Automation Account
resource "azurerm_automation_account" "automation_identity" {
  name                = azurerm_automation_account.automation.name
  location            = azurerm_automation_account.automation.location
  resource_group_name = azurerm_automation_account.automation.resource_group_name
  sku_name            = "Basic"

  identity {
    type = "SystemAssigned"
  }

  tags = local.common_tags

  lifecycle {
    create_before_destroy = true
  }
}

# Grant Automation Account permission to start/stop VM
resource "azurerm_role_assignment" "automation_vm_contributor" {
  scope                = azurerm_resource_group.rg.id
  role_definition_name = "Virtual Machine Contributor"
  principal_id         = azurerm_automation_account.automation_identity.identity[0].principal_id

  depends_on = [azurerm_automation_account.automation_identity]
}

# Schedule 1: Stop VM at 23:00 (night shutdown)
resource "azurerm_automation_schedule" "stop_night" {
  name                    = "schedule-stop-night"
  resource_group_name     = azurerm_resource_group.rg.name
  automation_account_name = azurerm_automation_account.automation.name
  frequency               = "Day"
  interval                = 1
  timezone                = var.auto_shutdown_timezone
  start_time              = formatdate("YYYY-MM-DD'T'23:00:00Z", timeadd(timestamp(), "24h"))
  description             = "Stop VM every night at 23:00"
}

# Schedule 2: Start VM at 06:30 (morning startup)
resource "azurerm_automation_schedule" "start_morning" {
  name                    = "schedule-start-morning"
  resource_group_name     = azurerm_resource_group.rg.name
  automation_account_name = azurerm_automation_account.automation.name
  frequency               = "Day"
  interval                = 1
  timezone                = var.auto_shutdown_timezone
  start_time              = formatdate("YYYY-MM-DD'T'06:30:00Z", timeadd(timestamp(), "24h"))
  description             = "Start VM every morning at 06:30"
}

# Schedule 3: Stop VM at 08:00 (workday shutdown)
resource "azurerm_automation_schedule" "stop_workday" {
  name                    = "schedule-stop-workday"
  resource_group_name     = azurerm_resource_group.rg.name
  automation_account_name = azurerm_automation_account.automation.name
  frequency               = "Day"
  interval                = 1
  timezone                = var.auto_shutdown_timezone
  start_time              = formatdate("YYYY-MM-DD'T'08:00:00Z", timeadd(timestamp(), "24h"))
  description             = "Stop VM every workday at 08:00"
}

# Schedule 4: Start VM at 15:00 (afternoon startup)
resource "azurerm_automation_schedule" "start_afternoon" {
  name                    = "schedule-start-afternoon"
  resource_group_name     = azurerm_resource_group.rg.name
  automation_account_name = azurerm_automation_account.automation.name
  frequency               = "Day"
  interval                = 1
  timezone                = var.auto_shutdown_timezone
  start_time              = formatdate("YYYY-MM-DD'T'15:00:00Z", timeadd(timestamp(), "24h"))
  description             = "Start VM every afternoon at 15:00"
}

# Link stop runbook to night schedule
resource "azurerm_automation_job_schedule" "stop_night" {
  resource_group_name     = azurerm_resource_group.rg.name
  automation_account_name = azurerm_automation_account.automation.name
  runbook_name            = azurerm_automation_runbook.stop_vm.name
  schedule_name           = azurerm_automation_schedule.stop_night.name
}

# Link start runbook to morning schedule
resource "azurerm_automation_job_schedule" "start_morning" {
  resource_group_name     = azurerm_resource_group.rg.name
  automation_account_name = azurerm_automation_account.automation.name
  runbook_name            = azurerm_automation_runbook.start_vm.name
  schedule_name           = azurerm_automation_schedule.start_morning.name
}

# Link stop runbook to workday schedule
resource "azurerm_automation_job_schedule" "stop_workday" {
  resource_group_name     = azurerm_resource_group.rg.name
  automation_account_name = azurerm_automation_account.automation.name
  runbook_name            = azurerm_automation_runbook.stop_vm.name
  schedule_name           = azurerm_automation_schedule.stop_workday.name
}

# Link start runbook to afternoon schedule
resource "azurerm_automation_job_schedule" "start_afternoon" {
  resource_group_name     = azurerm_resource_group.rg.name
  automation_account_name = azurerm_automation_account.automation.name
  runbook_name            = azurerm_automation_runbook.start_vm.name
  schedule_name           = azurerm_automation_schedule.start_afternoon.name
}
