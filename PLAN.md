# MoltbotAZ - Azure Deployment Plan
## Complete Step-by-Step Implementation Guide

**Project:** Deploy Moltbot AI agent system to Azure with security-first approach  
**Target:** Azure Student Subscription (~$100 credits, 12 months)  
**Region:** North Europe  
**IaC Tool:** Terraform  
**Timeline:** 7-14 days from zero to production

---

## 🎯 Project Goals

1. **Learn cloud operations** - Deploy production-grade infrastructure on Azure
2. **Security-first approach** - Key Vault, Managed Identity, NSG rules from day 1
3. **Cost optimization** - B-series VMs, auto-shutdown, budget alerts
4. **Professional workflow** - Terraform IaC, Git version control, documentation
5. **AI agent deployment** - Moltbot as messaging bridge to AI agents
6. **Portfolio material** - Demonstrate IT architecture skills

---

## 🏗️ Architecture Overview

```mermaid
graph TB
    subgraph "Local Development"
        A[Your Machine] -->|Terraform Deploy| B[Azure]
        A -->|SSH| C[VM]
        A -->|Discord App| D[Discord Server]
    end
    
    subgraph "Azure Infrastructure - North Europe"
        B -->|Contains| RG[Resource Group: rg-moltbot-prod]
        RG -->|Contains| C[VM: B2s Ubuntu 22.04]
        RG -->|Contains| KV[Key Vault: kv-moltbot-xxxxx]
        RG -->|Contains| NSG[Network Security Group]
        RG -->|Contains| DISK[Managed Disk: 64GB Standard]
        RG -->|Contains| PIP[Public IP]
        
        C -->|Uses| MI[Managed Identity]
        MI -->|Access Secrets| KV
        KV -->|Stores| SECRETS[Discord Token, API Keys]
        
        NSG -->|Allows SSH| YOURIP[Only Your IP]
        NSG -->|Allows Outbound| INTERNET[Internet: HTTPS/API]
        
        C -->|Auto-Shutdown| SCHEDULE[23:00-07:00]
    end
    
    subgraph "VM Runtime"
        C -->|Runs| DOCKER[Docker + Compose]
        DOCKER -->|Container 1| MOLTBOT[Moltbot Service]
        DOCKER -->|Container 2| PI[Pi Agent Runtime]
        MOLTBOT -->|Talks to| PI
    end
    
    subgraph "External Services"
        D -->|Bot Messages| MOLTBOT
        MOLTBOT -->|AI Responses| D
        PI -->|LLM Requests| OPENAI[Azure OpenAI / OpenAI API]
    end
    
    subgraph "Cost Controls"
        BUDGET[Budget Alerts: $20/$50/$80] -.->|Monitors| RG
        TAGS[Tags: project, environment, owner] -.->|Applied to| RG
    end
```

---

## 📋 Implementation Phases

### **Phase 0: Prerequisites (30 minutes)**

**What you need:**
- [ ] Windows machine with PowerShell or WSL
- [ ] Git installed
- [ ] Code editor (VS Code recommended)
- [ ] Azure Student account credentials
- [ ] Discord account (free)

**Installation checklist:**
```powershell
# Check Git
git --version

# Check if Azure CLI installed (we'll install if not)
az --version
```

---

### **Phase 1: Project Structure Setup (15 minutes)**

**Create local project structure:**

```
moltbotAZ/
├── .github/
│   ├── copilot-instructions.md
│   └── instructions/
│       ├── infrastructure.md
│       ├── security.md
│       └── agent.md
├── terraform/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── keyvault.tf
│   ├── vm.tf
│   ├── network.tf
│   └── budget.tf
├── docker/
│   └── docker-compose.yml
├── config/
│   └── moltbot-config.template.json5
├── scripts/
│   ├── setup-vm.sh
│   └── deploy-moltbot.sh
├── docs/
│   ├── PLAN.md (this file)
│   ├── SECURITY.md
│   └── CUSTOMIZATION.md
├── .gitignore
└── README.md
```

**Files to create:**
1. GitHub Copilot instructions for optimal assistance
2. Terraform modules for infrastructure
3. Docker Compose configuration
4. Deployment scripts
5. Documentation

---

### **Phase 2: Azure CLI Setup (20 minutes)**

**Step 2.1: Install Azure CLI**

**Windows (PowerShell as Administrator):**
```powershell
# Download and install
Invoke-WebRequest -Uri https://aka.ms/installazurecliwindows -OutFile .\AzureCLI.msi
Start-Process msiexec.exe -Wait -ArgumentList '/I AzureCLI.msi /quiet'
rm .\AzureCLI.msi

# Verify installation
az --version
```

**WSL/Linux:**
```bash
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
az --version
```

**Step 2.2: Login to Azure**

```bash
# Login interactively
az login

# List subscriptions
az account list --output table

# Set your Azure Student subscription as active
az account set --subscription "Azure for Students"

# Verify
az account show --output table
```

**Step 2.3: Check Credits and Quotas**

```bash
# Check available credits (if shown in billing)
az consumption budget list

# Check VM quota for B-series in North Europe
az vm list-usage --location northeurope --output table | grep -i "standard b"

# Verify available regions
az account list-locations --output table | grep -i europe
```

---

### **Phase 3: Discord Bot Setup (15 minutes)**

**Step 3.1: Create Discord Application**

1. Go to: https://discord.com/developers/applications
2. Click **"New Application"**
   - Name: `MoltbotAZ`
   - Agree to terms
3. Navigate to **"Bot"** tab (left sidebar)
4. Click **"Add Bot"** → Confirm
5. Under **"Token"** section:
   - Click **"Reset Token"** → Copy and save securely (you'll only see this once!)
   - Save to temporary file: `discord-token.txt` (DO NOT commit to Git)

**Step 3.2: Configure Bot Permissions**

In Bot settings:
- **Privileged Gateway Intents:**
  - ✅ Enable "MESSAGE CONTENT INTENT"
  - ✅ Enable "SERVER MEMBERS INTENT"
  - ⬜ Presence Intent (not needed)

**Step 3.3: Create Private Discord Server**

1. Open Discord app/web
2. Click **"+"** (Add a Server)
3. Choose **"Create My Own"** → **"For me and my friends"**
4. Name: `Moltbot Test Server`
5. Create server

**Step 3.4: Invite Bot to Server**

1. Back in Discord Developer Portal → Your app
2. Go to **"OAuth2"** → **"URL Generator"**
3. Select scopes:
   - ✅ `bot`
   - ✅ `applications.commands`
4. Select bot permissions:
   - ✅ Send Messages
   - ✅ Read Message History
   - ✅ Read Messages/View Channels
   - ✅ Embed Links
   - ✅ Attach Files
5. Copy generated URL → Paste in browser
6. Select your test server → Authorize

**Step 3.5: Get Your Discord User ID**

1. In Discord: Settings → Advanced → Enable "Developer Mode"
2. Right-click your username → Copy User ID
3. Save this ID (you'll need it for allowlist)

---

### **Phase 4: Terraform Infrastructure (60 minutes)**

**Step 4.1: Install Terraform**

**Windows (PowerShell):**
```powershell
# Using Chocolatey
choco install terraform

# OR download manually from https://www.terraform.io/downloads
```

**WSL/Linux:**
```bash
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform

# Verify
terraform --version
```

**Step 4.2: Get Your Public IP**

```bash
# Your current public IP (for NSG rule)
curl -s https://api.ipify.org
# Save this - you'll use it in terraform.tfvars
```

**Step 4.3: Initialize Terraform**

Terraform files will be created in next steps. Core structure:

**`terraform/variables.tf`** - Input variables
**`terraform/main.tf`** - Resource group, providers
**`terraform/keyvault.tf`** - Azure Key Vault
**`terraform/network.tf`** - VNet, NSG, Public IP
**`terraform/vm.tf`** - Virtual Machine
**`terraform/budget.tf`** - Cost alerts
**`terraform/outputs.tf`** - Output values

---

### **Phase 5: Deploy Infrastructure (45 minutes)**

**Workflow:**

```mermaid
graph LR
    A[terraform init] --> B[terraform plan]
    B --> C[Review Plan]
    C --> D{Approve?}
    D -->|Yes| E[terraform apply]
    D -->|No| F[Modify .tf files]
    F --> B
    E --> G[Infrastructure Live]
    G --> H[Store Outputs]
```

**Commands:**

```bash
cd terraform/

# Initialize Terraform (download Azure provider)
terraform init

# Create execution plan
terraform plan -out=tfplan

# Review what will be created
# Should show: Resource Group, VM, NSG, Key Vault, Managed Identity, etc.

# Apply infrastructure
terraform apply tfplan

# Wait ~5-10 minutes for resources to provision

# Save outputs
terraform output -json > ../outputs.json
terraform output vm_public_ip
```

**Expected Resources Created:**
- ✅ Resource Group: `rg-moltbot-prod`
- ✅ Key Vault: `kv-moltbot-{random}`
- ✅ VM: `vm-moltbot` (B2s, Ubuntu 22.04)
- ✅ Managed Identity: `id-moltbot-vm`
- ✅ NSG: `nsg-moltbot` (SSH from your IP only)
- ✅ Public IP: `pip-moltbot`
- ✅ Managed Disk: 64GB Standard
- ✅ Budget Alerts: $20, $50, $80

---

### **Phase 6: Store Secrets in Key Vault (15 minutes)**

**Step 6.1: Add Discord Token to Key Vault**

```bash
# Get Key Vault name from Terraform output
KV_NAME=$(terraform output -raw keyvault_name)

# Store Discord bot token
az keyvault secret set \
  --vault-name $KV_NAME \
  --name discord-bot-token \
  --value "YOUR_DISCORD_BOT_TOKEN_HERE"

# Verify
az keyvault secret show \
  --vault-name $KV_NAME \
  --name discord-bot-token \
  --query "value" -o tsv
```

**Step 6.2: Grant VM Managed Identity Access**

This should already be done by Terraform, but verify:

```bash
# Get Managed Identity principal ID
MI_PRINCIPAL=$(terraform output -raw managed_identity_principal_id)

# Verify Key Vault access policy
az keyvault show --name $KV_NAME --query "properties.accessPolicies"
```

---

### **Phase 7: VM Setup (30 minutes)**

**Step 7.1: SSH to VM**

```bash
# Get VM public IP
VM_IP=$(terraform output -raw vm_public_ip)

# SSH using generated key (Terraform creates this)
ssh -i ~/.ssh/moltbot_rsa azureuser@$VM_IP
```

**Step 7.2: Install Dependencies on VM**

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER

# Install Docker Compose
sudo apt install docker-compose-plugin -y

# Install Node.js 22 (required for Moltbot)
curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
sudo apt install -y nodejs

# Install Azure CLI on VM (for Key Vault access)
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# Verify installations
docker --version
docker compose version
node --version
az --version

# Login with Managed Identity
az login --identity

# Test Key Vault access
az keyvault secret show \
  --vault-name <KV_NAME> \
  --name discord-bot-token \
  --query "value" -o tsv
```

**Step 7.3: Create Project Directory**

```bash
# Create moltbot directory
mkdir -p ~/moltbot
cd ~/moltbot

# We'll clone Moltbot repo here in next phase
```

---

### **Phase 8: Deploy Moltbot (45 minutes)**

**Step 8.1: Clone Moltbot Repository**

```bash
cd ~/moltbot

# Clone official Moltbot repo
git clone https://github.com/badlogic/moltbot.git .

# Check structure
ls -la
# Should see: src/, package.json, docker/, etc.
```

**Step 8.2: Install Pi Agent**

Moltbot uses Pi as the agent runtime. Need to clone it:

```bash
cd ~/
git clone https://github.com/badlogic/pi-mono.git
cd pi-mono
npm install
npm run build

# Pi should now be available
```

**Step 8.3: Create Moltbot Configuration**

Create `~/moltbot/config.json5`:

```json5
{
  // Gateway configuration
  gateway: {
    host: "0.0.0.0",
    port: 8080,
    password: "changeme123" // Change this!
  },

  // Discord channel configuration
  channels: {
    discord: {
      token: "FROM_KEYVAULT", // Will inject this
      dm: {
        enabled: true,
        allowFrom: ["YOUR_DISCORD_USER_ID"] // From Phase 3.5
      },
      guilds: {
        "YOUR_GUILD_ID": { // Right-click server → Copy Server ID
          users: ["YOUR_DISCORD_USER_ID"],
          requireMention: false, // Bot responds to all your messages
          channels: {
            "YOUR_CHANNEL_ID": { allow: true } // Optional: specific channel
          }
        }
      }
    }
  },

  // Agent configuration
  agent: {
    type: "pi",
    config: {
      piPath: "/root/pi-mono", // Path to Pi installation
      model: "claude-3-5-sonnet-20241022", // Or gpt-4, etc.
      apiKey: "FROM_KEYVAULT" // Azure OpenAI or OpenAI key
    }
  },

  // Session configuration
  sessions: {
    main: {
      model: "claude-3-5-sonnet-20241022",
      systemPrompt: "You are a helpful AI assistant."
    }
  }
}
```

**Step 8.4: Create Secret Injection Script**

Create `~/moltbot/inject-secrets.sh`:

```bash
#!/bin/bash
set -e

# Get Key Vault name
KV_NAME="<YOUR_KV_NAME>"

# Fetch Discord token
DISCORD_TOKEN=$(az keyvault secret show \
  --vault-name $KV_NAME \
  --name discord-bot-token \
  --query "value" -o tsv)

# Fetch OpenAI API key (you'll add this to Key Vault)
OPENAI_KEY=$(az keyvault secret show \
  --vault-name $KV_NAME \
  --name openai-api-key \
  --query "value" -o tsv)

# Replace placeholders in config
sed -i "s/FROM_KEYVAULT_DISCORD/$DISCORD_TOKEN/g" config.json5
sed -i "s/FROM_KEYVAULT_OPENAI/$OPENAI_KEY/g" config.json5

echo "✅ Secrets injected successfully"
```

**Step 8.5: Create Docker Compose File**

Create `~/moltbot/docker-compose.yml`:

```yaml
version: '3.8'

services:
  moltbot:
    build: .
    container_name: moltbot
    restart: unless-stopped
    volumes:
      - ./config.json5:/app/config.json5:ro
      - ./data:/app/data
      - ../pi-mono:/root/pi-mono:ro
    environment:
      - NODE_ENV=production
      - TZ=Europe/Copenhagen
    ports:
      - "8080:8080"
    networks:
      - moltbot-network

networks:
  moltbot-network:
    driver: bridge
```

**Step 8.6: Start Moltbot**

```bash
cd ~/moltbot

# Inject secrets from Key Vault
./inject-secrets.sh

# Build and start
docker compose up -d

# Check logs
docker compose logs -f

# Should see: "Moltbot started", "Discord connected", etc.
```

---

### **Phase 9: Testing & Validation (30 minutes)**

**Step 9.1: Test Discord Connection**

1. Open Discord → Go to your test server
2. Send message: `Hello!`
3. Bot should respond (via Pi agent)

**Step 9.2: Verify Security**

```bash
# On VM - check NSG rules
az network nsg rule list \
  --resource-group rg-moltbot-prod \
  --nsg-name nsg-moltbot \
  --output table

# Should show: SSH allowed ONLY from your IP

# Check Key Vault access logs (optional)
az monitor activity-log list \
  --resource-group rg-moltbot-prod \
  --max-events 20
```

**Step 9.3: Verify Auto-Shutdown**

```bash
# Check shutdown schedule
az vm show \
  --resource-group rg-moltbot-prod \
  --name vm-moltbot \
  --query "scheduledEventsProfile" -o json
```

**Step 9.4: Monitor Costs**

1. Go to Azure Portal → Cost Management + Billing
2. Check current spend
3. Verify budget alerts are configured

---

### **Phase 10: Customization & Next Steps**

**Immediate Customizations:**

1. **Add RSS/YouTube monitoring:**
   - Create custom Pi tools for fetching content
   - Schedule cron jobs on VM
   - Store in SQLite/Postgres container

2. **Expand channels:**
   - Add Telegram bot (similar process)
   - Configure multi-channel routing

3. **Enhanced security:**
   - Rotate secrets monthly
   - Enable Azure Security Center
   - Set up log forwarding to Azure Monitor

4. **Cost optimization:**
   - Monitor actual usage
   - Consider downgrade to B1ms if sufficient
   - Adjust auto-shutdown window

**Learning Paths:**

- [ ] Add Azure Monitor for logging
- [ ] Implement CI/CD with GitHub Actions
- [ ] Create custom Pi agent tools
- [ ] Set up backup strategy
- [ ] Explore Azure Container Instances
- [ ] Add Application Insights

---

## 💰 Cost Breakdown

| Resource | Size/Type | Monthly Cost (Est.) |
|----------|-----------|---------------------|
| VM (B2s) | 2 vCPU, 4GB RAM | ~$30 |
| Managed Disk | 64GB Standard HDD | ~$2 |
| Public IP | Standard | ~$3 |
| Key Vault | 10K operations | ~$0.03 |
| NSG | Included | $0 |
| Bandwidth | <100GB outbound | ~$1 |
| **Total** | | **~$36/month** |

**With auto-shutdown (16 hours/day off):**
- VM cost: ~$30 × 33% = ~$10
- **New total: ~$16/month**

**Credits burn rate:**
- $100 credits ÷ $16/month = **~6 months runtime**
- Without shutdown: $100 ÷ $36 = **~2.7 months**

---

## 🔒 Security Checklist

- [ ] All secrets in Key Vault (no hardcoded tokens)
- [ ] NSG allows SSH only from your IP
- [ ] Managed Identity for Azure service access
- [ ] Discord allowlist configured (only your user ID)
- [ ] No public endpoints (except SSH)
- [ ] Auto-shutdown configured
- [ ] Budget alerts active
- [ ] Terraform state secured (will add remote backend)
- [ ] Git repo excludes secrets (.gitignore configured)
- [ ] SSH key-based auth (no passwords)

---

## 📚 Documentation References

- [Moltbot GitHub](https://github.com/badlogic/moltbot)
- [Pi Agent GitHub](https://github.com/badlogic/pi-mono)
- [Azure Terraform Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Discord Developer Portal](https://discord.com/developers/docs)
- [Azure Key Vault Best Practices](https://learn.microsoft.com/en-us/azure/key-vault/general/best-practices)

---

## 🎓 Learning Outcomes

By completing this project, you will have:

✅ Deployed production-grade infrastructure with Terraform  
✅ Implemented security-first cloud architecture  
✅ Configured Azure Key Vault and Managed Identities  
✅ Deployed containerized applications with Docker  
✅ Set up AI agent messaging bridge (Moltbot)  
✅ Configured cost controls and monitoring  
✅ Built portfolio-ready infrastructure project  
✅ Gained hands-on Azure operations experience

---

## 🚨 Troubleshooting

**VM won't start:**
```bash
az vm start --resource-group rg-moltbot-prod --name vm-moltbot
```

**Can't SSH:**
- Check NSG rules allow your current IP
- Verify SSH key path
- Try from Azure Portal → Bastion

**Moltbot not responding:**
```bash
# Check container logs
docker compose logs -f

# Restart
docker compose restart
```

**Key Vault access denied:**
```bash
# Re-login with Managed Identity
az login --identity

# Check access policies
az keyvault show --name <KV_NAME> --query "properties.accessPolicies"
```

---

**Next:** Start with Phase 1 - Create project structure and GitHub Copilot instructions.
