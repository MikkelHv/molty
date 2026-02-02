variable "project" {
  type        = string
  description = "Project name"
  default     = "moltbot"
}

variable "environment" {
  type        = string
  description = "Environment name"
  default     = "prod"
  
  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "Environment must be dev, test, or prod."
  }
}

variable "location" {
  type        = string
  description = "Azure region (will be validated by Azure policy at deployment)"
  default     = "northeurope"
}

variable "vm_size" {
  type        = string
  description = "Size of the virtual machine"
  default     = "Standard_B1s"
  
  validation {
    condition     = can(regex("^Standard_B", var.vm_size))
    error_message = "VM size must be B-series for cost optimization."
  }
}

variable "admin_username" {
  type        = string
  description = "Admin username for VM"
  default     = "azureuser"
}

variable "admin_ssh_public_key" {
  type        = string
  description = "SSH public key for VM access"
  # Will be provided via terraform.tfvars or CLI
}

variable "admin_ips" {
  type        = list(string)
  description = "List of admin IP addresses for SSH access (CIDR notation). Supports multiple IPs for dynamic IP scenarios."
  # Example: ["1.2.3.4/32", "5.6.7.8/32"]
  # Get your IP: curl -s https://api.ipify.org
  # Add multiple IPs if yours changes frequently
  
  validation {
    condition     = alltrue([for ip in var.admin_ips : can(cidrhost(ip, 0))])
    error_message = "All IPs must be in valid CIDR notation (e.g., 1.2.3.4/32)."
  }
}

variable "owner_email" {
  type        = string
  description = "Email of the resource owner"
  # For tagging and budget alerts
}

variable "os_disk_size_gb" {
  type        = number
  description = "Size of OS disk in GB"
  default     = 64
  
  validation {
    condition     = var.os_disk_size_gb >= 30 && var.os_disk_size_gb <= 128
    error_message = "OS disk size must be between 30 and 128 GB."
  }
}

variable "auto_shutdown_time" {
  type        = string
  description = "Daily auto-shutdown time (24h format, e.g., '2300')"
  default     = "2300"
  
  validation {
    condition     = can(regex("^([01][0-9]|2[0-3])[0-5][0-9]$", var.auto_shutdown_time))
    error_message = "Must be in 24h format (e.g., '2300' for 11 PM)."
  }
}

variable "auto_shutdown_timezone" {
  type        = string
  description = "Timezone for auto-shutdown schedule"
  default     = "Romance Standard Time"  # CET/CEST
}

variable "budget_amount" {
  type        = number
  description = "Monthly budget threshold in USD"
  default     = 50
  
  validation {
    condition     = var.budget_amount > 0 && var.budget_amount <= 100
    error_message = "Budget must be between 1 and 100 USD (within student credits)."
  }
}

variable "enable_auto_shutdown" {
  type        = bool
  description = "Enable auto-shutdown schedule for cost savings"
  default     = true
}
