# Key Vault for storing secrets
resource "azurerm_key_vault" "kv" {
  name                = local.kv_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  # Security settings
  soft_delete_retention_days = 90
  purge_protection_enabled   = true
  
  # Use RBAC instead of access policies (modern approach)
  enable_rbac_authorization = true
  
  # Network settings (allow public access for now - can restrict later)
  public_network_access_enabled = true
  
  tags = local.common_tags
}

# Get current Azure client config
data "azurerm_client_config" "current" {}

# Grant VM Managed Identity access to Key Vault secrets
resource "azurerm_role_assignment" "vm_keyvault_secrets_user" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_linux_virtual_machine.vm.identity[0].principal_id
  
  depends_on = [azurerm_linux_virtual_machine.vm]
}

# Grant current user access to manage secrets (for initial setup)
resource "azurerm_role_assignment" "current_user_keyvault_admin" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Administrator"
  principal_id         = data.azurerm_client_config.current.object_id
}

# Optional: Create placeholder secrets (values will be updated manually)
# Uncomment after first deployment when you have actual tokens

# resource "azurerm_key_vault_secret" "discord_token_placeholder" {
#   name         = "discord-bot-token"
#   value        = "PLACEHOLDER-UPDATE-THIS"
#   key_vault_id = azurerm_key_vault.kv.id
#   
#   depends_on = [azurerm_role_assignment.current_user_keyvault_admin]
#   
#   lifecycle {
#     ignore_changes = [value]  # Don't overwrite manual updates
#   }
# }
