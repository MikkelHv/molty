# MoltbotAZ - Azure AI Agent Platform

**Production-grade Moltbot deployment on Azure with Terraform, security-first architecture, and cost optimization.**

[![Terraform](https://img.shields.io/badge/IaC-Terraform-623CE4?logo=terraform)](https://www.terraform.io/)
[![Azure](https://img.shields.io/badge/Cloud-Azure-0078D4?logo=microsoft-azure)](https://azure.microsoft.com/)
[![Moltbot](https://img.shields.io/badge/Agent-Moltbot-00D9FF)](https://github.com/badlogic/moltbot)

---

## 🎯 Project Overview

Deploy [Moltbot](https://github.com/badlogic/moltbot) (multi-channel AI messaging bridge) to Azure with enterprise-grade security, Infrastructure as Code, and cost controls. Built as a learning platform for IT architecture students.

**Key Features:**
- ✅ **Security-first:** Azure Key Vault, Managed Identity, NSG restrictions
- ✅ **Infrastructure as Code:** Complete Terraform configuration
- ✅ **Cost-optimized:** B-series VMs, auto-shutdown, budget alerts
- ✅ **Production-ready:** Docker containers, monitoring, logging
- ✅ **Multi-channel:** Discord (primary), extensible to Telegram/WhatsApp

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────┐
│  Azure (North Europe)                                   │
│                                                          │
│  ┌────────────────────────────────────────────────┐    │
│  │  Resource Group: rg-moltbot-prod               │    │
│  │                                                 │    │
│  │  ├─ VM (B2s, Ubuntu 22.04)                     │    │
│  │  │  ├─ Docker: Moltbot + Pi Agent              │    │
│  │  │  └─ Managed Identity → Key Vault            │    │
│  │  │                                              │    │
│  │  ├─ Key Vault (secrets: Discord token, API keys) │  │
│  │  ├─ NSG (SSH: your IP only)                    │    │
│  │  ├─ Public IP                                   │    │
│  │  ├─ Auto-shutdown (23:00-07:00)                │    │
│  │  └─ Budget Alerts ($20/$50/$80)                │    │
│  └────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────┘
         ▲                              │
         │ SSH (your IP)                │ HTTPS (Discord API)
         │                              ▼
    Your Machine                   Discord Server
```

---

## 📚 Documentation

- **[PLAN.md](PLAN.md)** - Complete step-by-step deployment guide (START HERE)
- **[.github/copilot-instructions.md](.github/copilot-instructions.md)** - GitHub Copilot configuration
- **[.github/instructions/](. github/instructions/)** - Specialized instructions (infrastructure, security, agent)

---

## 🚀 Quick Start

### Prerequisites

- Azure Student subscription (~$100 credits)
- Windows/Linux/macOS with terminal
- Git installed

### 1. Install Tools

```bash
# Azure CLI
# Windows: https://aka.ms/installazurecliwindows
# Linux: curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# Terraform
# Windows (Chocolatey): choco install terraform
# Linux: https://developer.hashicorp.com/terraform/install

# Verify
az --version
terraform --version
```

### 2. Clone Repository

```bash
git clone <your-repo-url>
cd moltbotAZ
```

### 3. Azure Login

```bash
az login
az account set --subscription "Azure for Students"
```

### 4. Create Discord Bot

1. Go to [Discord Developer Portal](https://discord.com/developers/applications)
2. Create New Application → Add Bot
3. Copy bot token (save securely, never commit to Git)
4. Enable "Message Content Intent" and "Server Members Intent"
5. Create private Discord server
6. Invite bot to server (see [PLAN.md](PLAN.md) Phase 3)

### 5. Generate SSH Keys

```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/moltbot_rsa -C "moltbot-azure"
```

### 6. Configure Terraform

```bash
cd terraform

# Copy example variables
cp terraform.tfvars.example terraform.tfvars

# Edit terraform.tfvars with your values:
# - admin_ssh_public_key (from ~/.ssh/moltbot_rsa.pub)
# - admin_ip (get with: curl -s https://api.ipify.org)
# - owner_email
```

### 7. Deploy Infrastructure

```bash
# Initialize Terraform
terraform init

# Preview changes
terraform plan

# Deploy (takes ~5-10 minutes)
terraform apply

# Save outputs
terraform output -json > ../outputs.json
terraform output vm_public_ip
```

### 8. Store Discord Token in Key Vault

```bash
# Get Key Vault name from output
KV_NAME=$(terraform output -raw keyvault_name)

# Store Discord bot token
az keyvault secret set \
  --vault-name $KV_NAME \
  --name discord-bot-token \
  --value "YOUR_DISCORD_BOT_TOKEN"
```

### 9. Setup VM

```bash
# SSH to VM
VM_IP=$(terraform output -raw vm_public_ip)
ssh -i ~/.ssh/moltbot_rsa azureuser@$VM_IP

# Run setup script
curl -fsSL https://raw.githubusercontent.com/<your-repo>/main/scripts/setup-vm.sh -o setup-vm.sh
chmod +x setup-vm.sh
./setup-vm.sh <keyvault-name>

# Logout and login again (for Docker group)
exit
ssh -i ~/.ssh/moltbot_rsa azureuser@$VM_IP
```

### 10. Deploy Moltbot

```bash
# Get Discord user ID (enable Developer Mode in Discord, right-click username)
# Run deployment script
curl -fsSL https://raw.githubusercontent.com/<your-repo>/main/scripts/deploy-moltbot.sh -o deploy-moltbot.sh
chmod +x deploy-moltbot.sh
./deploy-moltbot.sh <keyvault-name> <your-discord-user-id>

# Check logs
docker compose logs -f
```

### 11. Test

1. Open Discord
2. Send DM to your bot: "Hello!"
3. Bot should respond via AI agent

🎉 **You're live!**

---

## 💰 Cost Estimate

| Resource | Configuration | Monthly Cost |
|----------|---------------|--------------|
| VM (B2s) | 2 vCPU, 4GB RAM | ~$30 |
| VM (with auto-shutdown 16h/day) | 33% runtime | ~$10 |
| Managed Disk | 64GB Standard HDD | ~$2 |
| Public IP | Standard | ~$3 |
| Key Vault | <10K operations | ~$0.03 |
| **Total** | **With auto-shutdown** | **~$15-16/month** |

**Credits burn rate:** $100 ÷ $16/month = **~6 months runtime**

---

## 🔒 Security Features

- ✅ All secrets in Azure Key Vault (zero hardcoded credentials)
- ✅ Managed Identity for VM ↔ Azure service authentication
- ✅ NSG: SSH only from your IP (no 0.0.0.0/0)
- ✅ SSH key-based auth (no passwords)
- ✅ Discord allowlist (only authorized users)
- ✅ Outbound-only architecture (no exposed APIs)
- ✅ Soft delete + purge protection on Key Vault
- ✅ Auto-shutdown for cost control

---

## 📊 Monitoring & Cost Control

**Budget Alerts:**
- Email at 40% ($20), 80% ($40), 100% ($50), 120% ($60)

**Auto-Shutdown:**
- VM shuts down at 23:00 CET (11 PM)
- Manual start: `az vm start --resource-group rg-moltbot-prod --name vm-moltbot`

**Cost Monitoring:**
```bash
# Check current spend
az consumption usage list --output table

# View budget status
az consumption budget show --budget-name budget-moltbot-monthly
```

---

## 🛠️ Common Operations

### SSH to VM
```bash
ssh -i ~/.ssh/moltbot_rsa azureuser@$(cd terraform && terraform output -raw vm_public_ip)
```

### View Moltbot Logs
```bash
ssh azureuser@<VM_IP> "docker compose -f ~/moltbot/docker-compose.yml logs -f"
```

### Restart Moltbot
```bash
ssh azureuser@<VM_IP> "docker compose -f ~/moltbot/docker-compose.yml restart"
```

### Update Configuration
```bash
# Edit config on VM
ssh azureuser@<VM_IP>
cd ~/moltbot
nano config.json5

# Restart to apply
docker compose restart
```

### Rotate Discord Token
```bash
# Update in Key Vault
az keyvault secret set --vault-name <KV_NAME> --name discord-bot-token --value "NEW_TOKEN"

# Restart Moltbot (it will fetch new token)
ssh azureuser@<VM_IP> "docker compose -f ~/moltbot/docker-compose.yml restart"
```

### Destroy Infrastructure
```bash
cd terraform
terraform destroy  # WARNING: Deletes everything!
```

---

## 🧪 Customization

### Add RSS Monitoring

See [docs/CUSTOMIZATION.md](docs/CUSTOMIZATION.md) for:
- Custom Pi agent tools
- Scheduled content curation
- Multi-channel routing
- Advanced agent configurations

### Add Telegram Support

1. Create Telegram bot via [@BotFather](https://t.me/botfather)
2. Store token in Key Vault: `az keyvault secret set --vault-name <KV_NAME> --name telegram-bot-token --value "TOKEN"`
3. Update `config.json5` with Telegram configuration
4. Restart Moltbot

---

## 📖 Learning Resources

- [Moltbot Documentation](https://github.com/badlogic/moltbot)
- [Pi Agent Framework](https://github.com/badlogic/pi-mono)
- [Azure Terraform Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Discord Bot Development](https://discord.com/developers/docs)
- [Azure Key Vault Best Practices](https://learn.microsoft.com/en-us/azure/key-vault/general/best-practices)

---

## 🎓 Learning Outcomes

By completing this project, you will understand:

- ✅ Infrastructure as Code with Terraform
- ✅ Cloud security best practices (Key Vault, Managed Identity, NSG)
- ✅ Azure resource management and cost optimization
- ✅ Container orchestration with Docker Compose
- ✅ AI agent deployment and configuration
- ✅ Multi-channel messaging architectures
- ✅ DevOps workflows (IaC, version control, automation)

---

## 🤝 Contributing

This is a personal learning project. Feel free to fork and adapt for your own use.

---

## 📄 License

MIT License - see LICENSE file for details.

Moltbot and Pi are separate projects with their own licenses. See:
- [Moltbot License](https://github.com/badlogic/moltbot/blob/main/LICENSE)
- [Pi License](https://github.com/badlogic/pi-mono/blob/main/LICENSE)

---

## 🙋 Support

- Issues: Open a GitHub issue
- Documentation: See [PLAN.md](PLAN.md) for detailed walkthrough
- Moltbot-specific: [Moltbot GitHub](https://github.com/badlogic/moltbot/issues)

---

**Built with ❤️ for learning cloud architecture and AI agent deployment.**
