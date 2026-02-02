# Security Instructions

**Applies to:** All files in the project

## Security-First Principles

### Secrets Management

**NEVER commit secrets to Git:**
```bash
# Add to .gitignore
*.tfvars      # May contain sensitive values
*.env         # Environment files
config.json5  # Actual config (not template)
*.pem         # Private keys
*.key         # Key files
discord-token.txt
```

**Always use Azure Key Vault:**
```hcl
# Store secret in Key Vault
resource "azurerm_key_vault_secret" "discord_token" {
  name         = "discord-bot-token"
  value        = var.discord_token  # From secure input, not in code
  key_vault_id = azurerm_key_vault.kv.id
}
```

**Retrieve secrets at runtime:**
```bash
# On VM with Managed Identity
az keyvault secret show \
  --vault-name $KV_NAME \
  --name discord-bot-token \
  --query "value" -o tsv
```

### Network Security

**NSG Rules - Least Privilege:**

✅ **Allow SSH from specific IP only:**
```hcl
source_address_prefix = "1.2.3.4/32"  # Your IP
```

❌ **NEVER do this in production:**
```hcl
source_address_prefix = "0.0.0.0/0"  # Exposed to internet!
```

**Outbound-only architecture:**
- Agents should make outbound API calls only
- No inbound connections except SSH for management
- Use Azure Bastion for even better SSH security (later enhancement)

### Authentication

**SSH Keys Only (No Passwords):**

```hcl
resource "azurerm_linux_virtual_machine" "vm" {
  # ... other config ...
  
  disable_password_authentication = true
  
  admin_ssh_key {
    username   = var.admin_username
    public_key = file("~/.ssh/moltbot_rsa.pub")
  }
}
```

**Generate strong SSH keys:**
```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/moltbot_rsa -C "moltbot-azure-vm"
```

### Managed Identity Best Practices

**Use System-Assigned Managed Identity:**
```hcl
identity {
  type = "SystemAssigned"  # Lifecycle tied to VM
}
```

**Grant minimal permissions:**
```hcl
# Only "Key Vault Secrets User" role, not "Contributor"
role_definition_name = "Key Vault Secrets User"
```

**Never use:**
- Service principals if Managed Identity is available
- Access keys for Azure Storage (use Managed Identity)
- Connection strings (use Managed Identity + RBAC)

### Discord/Moltbot Security

**Allowlist Configuration:**

```json5
{
  channels: {
    discord: {
      dm: {
        enabled: true,
        allowFrom: [
          "123456789012345678"  // Only YOUR Discord user ID
        ]
      },
      guilds: {
        "987654321098765432": {  // Your server ID
          users: [
            "123456789012345678"  // Only YOUR user ID
          ],
          requireMention: true,  // Require @mention in groups
          channels: {
            // Optionally restrict to specific channels
          }
        }
      }
    }
  }
}
```

**Bot Permissions:**
- Only grant necessary Discord permissions
- Never grant "Administrator" permission
- Disable "Public Bot" in Discord Developer Portal (private bot only)

### Key Vault Configuration

**Enable Protection Features:**
```hcl
resource "azurerm_key_vault" "kv" {
  # ... other config ...
  
  soft_delete_retention_days = 90
  purge_protection_enabled   = true  # Prevent accidental deletion
  
  # Disable public access if using Private Endpoint (advanced)
  public_network_access_enabled = true  # For now
  
  # Use RBAC instead of access policies
  enable_rbac_authorization = true
}
```

**Network Restrictions (Optional Enhancement):**
```hcl
network_acls {
  default_action = "Deny"
  bypass         = "AzureServices"
  ip_rules       = [var.admin_ip]  # Only your IP
}
```

### Audit Logging

**Enable diagnostic settings:**
```hcl
resource "azurerm_monitor_diagnostic_setting" "kv_logs" {
  name               = "kv-audit-logs"
  target_resource_id = azurerm_key_vault.kv.id
  
  log_analytics_workspace_id = azurerm_log_analytics_workspace.law.id
  
  log {
    category = "AuditEvent"
    enabled  = true
  }
}
```

### Secret Rotation

**Plan for rotation:**
1. Generate new Discord bot token quarterly
2. Update Key Vault secret
3. Restart Moltbot (it will fetch new token)
4. Revoke old token in Discord Developer Portal

**Automate with scripts:**
```bash
# rotate-discord-token.sh
#!/bin/bash
NEW_TOKEN="$1"
KV_NAME="kv-moltbot-xxxxx"

az keyvault secret set \
  --vault-name $KV_NAME \
  --name discord-bot-token \
  --value "$NEW_TOKEN"

echo "✅ Token rotated. Restart Moltbot to apply."
```

### Vulnerability Management

**Keep systems updated:**
```bash
# On VM - run weekly
sudo apt update && sudo apt upgrade -y

# Update Docker images
docker compose pull
docker compose up -d
```

**Monitor security advisories:**
- Moltbot GitHub repository
- Pi Agent repository
- Azure Security Center recommendations
- Discord API changes

## Security Checklist

### Before Deployment

- [ ] No secrets in Git repository
- [ ] `.gitignore` covers all sensitive files
- [ ] SSH key generated (not password auth)
- [ ] NSG restricts SSH to your IP only
- [ ] Key Vault soft delete enabled
- [ ] Managed Identity configured for VM
- [ ] Discord bot set to private (not public)
- [ ] Allowlist configured in Moltbot

### After Deployment

- [ ] Verify SSH access works (from your IP only)
- [ ] Test Key Vault secret retrieval works
- [ ] Confirm Moltbot only responds to allowlisted users
- [ ] Check no other ports are publicly accessible
- [ ] Review NSG effective rules
- [ ] Verify auto-shutdown schedule is active
- [ ] Enable Azure Security Center (free tier)

### Ongoing Maintenance

- [ ] Review audit logs monthly
- [ ] Rotate Discord token quarterly
- [ ] Update VM and containers weekly
- [ ] Review Key Vault access logs
- [ ] Check for new security recommendations in Azure Portal
- [ ] Update SSH keys annually
- [ ] Review and update allowlists as needed

## Incident Response

**If credentials compromised:**

1. **Immediately revoke** in Discord Developer Portal
2. **Rotate** Key Vault secret
3. **Review** audit logs for unauthorized access
4. **Check** Moltbot logs for suspicious activity
5. **Update** allowlists if user IDs were exposed
6. **Document** incident and lessons learned

**If VM compromised:**

1. **Shutdown** VM immediately
2. **Create snapshot** for forensics
3. **Deploy new VM** from clean Terraform state
4. **Rotate all secrets**
5. **Review** NSG rules and logs
6. **Strengthen** security controls

## Compliance Considerations

**Data residency:**
- All resources in North Europe (GDPR-friendly)
- No cross-region data replication

**Data minimization:**
- Only store necessary conversation history
- Configure Moltbot data retention policies
- Regularly clean up old logs

**Access control:**
- Document who has access to what
- Use Azure RBAC for Azure resources
- Maintain allowlist documentation for Moltbot

---

**Remember:** Security is not a one-time setup. Continuously monitor, update, and improve security posture.
