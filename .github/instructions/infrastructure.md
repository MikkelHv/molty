# Infrastructure Instructions

**Applies to:** `**/*.tf`, `**/*.tfvars`

## Azure Terraform Best Practices

### Resource Naming

Follow Azure naming conventions:
```
{resource-type}-{project}-{environment}-{region}
vm-moltbot-prod-neu
kv-moltbot-prod-neu
```

Exception: Key Vault names must be globally unique, append random suffix:
```
kv-moltbot-{random}
```

### Resource Tagging

ALL resources must have these tags:
```hcl
tags = {
  project     = "moltbot"
  environment = var.environment
  owner       = "your-email@example.com"
  cost-center = "learning"
  managed-by  = "terraform"
}
```

### VM Sizing for Cost Optimization

**Burstable workloads (agents, dev/test):**
- B1s: 1 vCPU, 1 GB RAM (~$8/month) - minimal workload
- B1ms: 1 vCPU, 2 GB RAM (~$15/month) - light workload
- B2s: 2 vCPU, 4 GB RAM (~$30/month) - recommended for Moltbot

**When to use each:**
- B1s: Testing, very light agents
- B1ms: Single lightweight agent
- B2s: Moltbot + Pi agent + containers (recommended start)

**NEVER use unless justified:**
- D-series (general purpose - expensive)
- F-series (compute optimized - overkill)
- E-series (memory optimized - very expensive)

### Security Defaults

**Network Security Groups:**
```hcl
# SSH rule - ALWAYS restrict to specific IP
security_rule {
  name                       = "AllowSSH"
  priority                   = 100
  direction                  = "Inbound"
  access                     = "Allow"
  protocol                   = "Tcp"
  source_port_range          = "*"
  destination_port_range     = "22"
  source_address_prefix      = var.admin_ip  # YOUR IP ONLY
  destination_address_prefix = "*"
}

# Deny all other inbound by default
security_rule {
  name                       = "DenyAllInbound"
  priority                   = 4096
  direction                  = "Inbound"
  access                     = "Deny"
  protocol                   = "*"
  source_port_range          = "*"
  destination_port_range     = "*"
  source_address_prefix      = "*"
  destination_address_prefix = "*"
}
```

**Key Vault:**
```hcl
# Enable soft delete and purge protection
soft_delete_retention_days = 90
purge_protection_enabled   = true

# Use Azure RBAC (preferred over access policies)
enable_rbac_authorization = true
```

### Managed Identity Pattern

Always prefer Managed Identity over service principals:

```hcl
resource "azurerm_linux_virtual_machine" "vm" {
  # ... other config ...
  
  identity {
    type = "SystemAssigned"
  }
}

# Grant Key Vault access
resource "azurerm_role_assignment" "vm_keyvault" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_linux_virtual_machine.vm.identity[0].principal_id
}
```

### Auto-Shutdown Configuration

For cost savings on dev/test VMs:

```hcl
resource "azurerm_dev_test_global_vm_shutdown_schedule" "shutdown" {
  virtual_machine_id = azurerm_linux_virtual_machine.vm.id
  location           = azurerm_resource_group.rg.location
  enabled            = true

  daily_recurrence_time = "2300"  # 11 PM
  timezone              = "Romance Standard Time"  # CET/CEST

  notification_settings {
    enabled = false
  }
}
```

### Budget Alerts

Always configure cost alerts:

```hcl
resource "azurerm_consumption_budget_resource_group" "budget" {
  name              = "budget-moltbot-monthly"
  resource_group_id = azurerm_resource_group.rg.id

  amount     = 50  # $50/month threshold
  time_grain = "Monthly"

  time_period {
    start_date = "2026-01-01T00:00:00Z"
  }

  notification {
    enabled   = true
    threshold = 40  # Alert at 40% ($20)
    operator  = "GreaterThan"
    
    contact_emails = [
      "your-email@example.com"
    ]
  }

  notification {
    enabled   = true
    threshold = 80  # Alert at 80% ($40)
    operator  = "GreaterThan"
    
    contact_emails = [
      "your-email@example.com"
    ]
  }

  notification {
    enabled   = true
    threshold = 100  # Alert at 100% ($50)
    operator  = "GreaterThan"
    
    contact_emails = [
      "your-email@example.com"
    ]
  }
}
```

### Storage Selection

**Managed Disks:**
- Standard HDD: Default for agent workloads ($1-2/month for 64GB)
- Premium SSD: Only if proven performance issues

```hcl
os_disk {
  caching              = "ReadWrite"
  storage_account_type = "Standard_LRS"  # NOT Premium_LRS
  disk_size_gb         = 64
}
```

### Remote State Configuration

Store Terraform state in Azure Storage:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "sttfstatemoltbot"
    container_name       = "tfstate"
    key                  = "moltbot.tfstate"
  }
}
```

### Variable Validation

Add validation to prevent mistakes:

```hcl
variable "vm_size" {
  type        = string
  description = "Size of the virtual machine"
  default     = "Standard_B2s"
  
  validation {
    condition     = can(regex("^Standard_B", var.vm_size))
    error_message = "VM size must be B-series for cost optimization."
  }
}

variable "admin_ip" {
  type        = string
  description = "Admin IP address for SSH access"
  
  validation {
    condition     = can(regex("^[0-9]{1,3}\\.[0-9]{1,3}\\.[0-9]{1,3}\\.[0-9]{1,3}$", var.admin_ip))
    error_message = "Must be a valid IPv4 address."
  }
}
```

### Output Sensitive Values Correctly

```hcl
output "vm_public_ip" {
  value       = azurerm_public_ip.pip.ip_address
  description = "Public IP of the VM"
}

output "keyvault_name" {
  value       = azurerm_key_vault.kv.name
  description = "Name of the Key Vault"
}

# NEVER output secrets
# BAD: output "admin_password" { value = random_password.admin.result }
```

## Common Pitfalls to Avoid

❌ **Don't:**
- Use `0.0.0.0/0` for SSH source IP
- Hardcode secrets in variables or locals
- Forget resource tags
- Use expensive VM sizes by default
- Skip `terraform plan` before apply
- Modify resources manually in Portal (defeats IaC)
- Use Premium storage unnecessarily
- Forget to configure budget alerts

✅ **Do:**
- Use specific IP ranges for SSH
- Store all secrets in Key Vault
- Tag every resource
- Start with B-series VMs
- Always review plan output
- Make ALL changes via Terraform
- Use Standard storage by default
- Set up cost alerts immediately
