output "resource_group_name" {
  value       = azurerm_resource_group.rg.name
  description = "Name of the resource group"
}

output "vm_name" {
  value       = azurerm_linux_virtual_machine.vm.name
  description = "Name of the virtual machine"
}

output "vm_public_ip" {
  value       = azurerm_public_ip.pip.ip_address
  description = "Public IP address of the VM"
}

output "vm_private_ip" {
  value       = azurerm_network_interface.nic.private_ip_address
  description = "Private IP address of the VM"
}

output "keyvault_name" {
  value       = azurerm_key_vault.kv.name
  description = "Name of the Key Vault"
}

output "keyvault_uri" {
  value       = azurerm_key_vault.kv.vault_uri
  description = "URI of the Key Vault"
}

output "managed_identity_principal_id" {
  value       = azurerm_linux_virtual_machine.vm.identity[0].principal_id
  description = "Principal ID of the VM's managed identity"
}

output "ssh_command" {
  value       = "ssh -i ~/.ssh/moltbot_rsa ${var.admin_username}@${azurerm_public_ip.pip.ip_address}"
  description = "SSH command to connect to VM"
}

output "nsg_name" {
  value       = azurerm_network_security_group.nsg.name
  description = "Name of the Network Security Group"
}

output "auto_shutdown_enabled" {
  value       = var.enable_auto_shutdown
  description = "Whether built-in auto-shutdown is enabled (replaced by Azure Automation)"
}

output "auto_shutdown_time" {
  value       = var.enable_auto_shutdown ? var.auto_shutdown_time : "disabled"
  description = "Built-in auto-shutdown time (see automation.tf for actual schedules)"
}

output "automation_account_name" {
  value       = azurerm_automation_account.automation.name
  description = "Name of the Azure Automation account managing VM schedules"
}

output "vm_schedules" {
  value = <<-EOT
    VM Start/Stop Schedules (Romance Standard Time):
    - 23:00: Stop (night shutdown)
    - 06:30: Start (morning startup)
    - 08:00: Stop (workday shutdown - when you're at work)
    - 15:00: Start (afternoon startup - when you come home)
    
    Manual override:
    - Start: az vm start --resource-group ${azurerm_resource_group.rg.name} --name ${local.vm_name}
    - Stop: az vm deallocate --resource-group ${azurerm_resource_group.rg.name} --name ${local.vm_name}
  EOT
  description = "VM automation schedules and manual control commands"
}

# Instructions for next steps
output "next_steps" {
  value = <<-EOT
    ✅ Infrastructure deployed successfully!
    
    Next steps:
    
    1. Store Discord bot token in Key Vault:
       az keyvault secret set --vault-name ${azurerm_key_vault.kv.name} --name discord-bot-token --value "YOUR_TOKEN"
    
    2. SSH to VM:
       ssh -i ~/.ssh/moltbot_rsa ${var.admin_username}@${azurerm_public_ip.pip.ip_address}
    
    3. On VM, verify Key Vault access:
       az login --identity
       az keyvault secret show --vault-name ${azurerm_key_vault.kv.name} --name discord-bot-token
    
    4. Follow deployment guide in PLAN.md (Phase 7+)
    
    Resources created:
    - Resource Group: ${azurerm_resource_group.rg.name}
    - VM: ${azurerm_linux_virtual_machine.vm.name} (${var.vm_size})
    - Key Vault: ${azurerm_key_vault.kv.name}
    - Public IP: ${azurerm_public_ip.pip.ip_address}
    - Auto-shutdown: ${var.enable_auto_shutdown ? "Enabled at ${var.auto_shutdown_time}" : "Disabled"}
  EOT
  description = "Instructions for next steps after deployment"
}
