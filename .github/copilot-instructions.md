# GitHub Copilot Instructions - MoltbotAZ

## 🧠 Project Context

**Project Name:** MoltbotAZ  
**Type:** Cloud Infrastructure + AI Agent Platform  
**Primary Technologies:** Terraform, Azure, Docker, Node.js, TypeScript  
**Architecture:** VM-based Moltbot deployment with security-first approach  
**Goal:** Learn cloud operations, IaC, and AI agent deployment on Azure Student subscription

## 📁 Project Structure

```
moltbotAZ/
├── terraform/          # Infrastructure as Code
├── docker/             # Container configurations
├── config/             # Moltbot configuration templates
├── scripts/            # Deployment and setup scripts
├── docs/               # Documentation
└── .github/            # GitHub and Copilot instructions
```

## 🔧 Technology Stack

- **Cloud Provider:** Azure (North Europe region)
- **IaC Tool:** Terraform
- **Compute:** Azure VM (B2s - 2 vCPU, 4GB RAM)
- **OS:** Ubuntu 22.04 LTS
- **Container Runtime:** Docker + Docker Compose
- **Application:** Moltbot (Node.js/TypeScript messaging bridge)
- **Agent Runtime:** Pi (AI agent framework)
- **Messaging Platform:** Discord (primary), extensible to Telegram/WhatsApp
- **Security:** Azure Key Vault, Managed Identity, Network Security Groups

## 🧶 Coding Standards & Patterns

### Infrastructure (Terraform)

✅ **TO FOLLOW:**
- Use modular Terraform files (main.tf, variables.tf, outputs.tf, resource-specific .tf files)
- Always use variables for configurable values (no hardcoded strings)
- Tag ALL resources with: `project`, `environment`, `owner`, `cost-center`
- Use Azure naming conventions: `{resource-type}-{project}-{environment}` (e.g., `vm-moltbot-prod`)
- Prefer B-series VMs for burstable workloads (cost-optimized)
- Use Standard storage instead of Premium unless explicitly needed
- Implement Managed Identity over service principals
- Store all secrets in Azure Key Vault (never in code or variables)
- Use Network Security Groups with principle of least privilege
- Enable auto-shutdown schedules for cost control
- Use remote backend for Terraform state (Azure Storage)

🚫 **TO AVOID:**
- Hardcoded secret values in .tf files
- Opening ports to 0.0.0.0/0 (except necessary outbound)
- Using passwords for authentication (prefer SSH keys, Managed Identity)
- Premium storage for non-critical workloads
- Expensive VM sizes (avoid D-series, F-series unless required)
- Forgetting resource tags
- Manual Azure Portal changes (everything in Terraform)

### Docker & Containerization

✅ **TO FOLLOW:**
- Use Docker Compose for multi-container applications
- Mount config files as read-only volumes (`:ro`)
- Use named volumes for persistent data
- Set restart policies (`unless-stopped` for production)
- Use bridge networks for container isolation
- Set timezone explicitly in containers (`TZ=Europe/Copenhagen`)
- Use multi-stage builds for smaller images
- Run containers as non-root users when possible

🚫 **TO AVOID:**
- Running containers in privileged mode unnecessarily
- Exposing internal ports publicly without NSG protection
- Storing secrets in Dockerfile or docker-compose.yml
- Using `latest` tags in production (pin specific versions)

### Security Practices

✅ **TO FOLLOW:**
- All API keys, tokens, passwords stored in Azure Key Vault
- Use Managed Identity for VM-to-Azure service authentication
- SSH key-based authentication only (no password auth)
- NSG rules: allow only specific IPs for SSH
- Implement allowlists in Moltbot configuration (Discord user IDs)
- Rotate secrets regularly
- Use HTTPS/TLS for all external communications
- Enable Azure Security Center recommendations
- Review audit logs periodically
- Implement least privilege access (RBAC)

🚫 **TO AVOID:**
- Hardcoded secrets anywhere in code
- Committing `.env` files or credentials to Git
- Opening SSH to the internet (0.0.0.0/0)
- Disabling security features for convenience
- Using root/admin accounts for routine operations
- Ignoring security alerts or budget warnings

### Moltbot Configuration

✅ **TO FOLLOW:**
- Use JSON5 format for configuration (supports comments)
- Implement allowlists for all channels (Discord, Telegram, etc.)
- Configure session isolation (DMs vs groups)
- Use environment-specific configs (dev, prod)
- Document all configuration options
- Use `requireMention: true` in public channels
- Configure proper message queueing for multiple requests
- Set sensible rate limits

🚫 **TO AVOID:**
- Allowing all users (use allowlists)
- Exposing bot tokens in config files
- Running without session isolation
- Ignoring bot-to-bot message loops
- Missing error handling in custom tools

## 🧪 Development Workflow

### Terraform Changes

1. Make changes to `.tf` files
2. Run `terraform fmt` to format
3. Run `terraform validate` to check syntax
4. Run `terraform plan` to preview changes
5. Review plan output carefully
6. Run `terraform apply` only after approval
7. Commit both `.tf` files and updated state

### Docker Changes

1. Modify `docker-compose.yml` or Dockerfiles
2. Test locally if possible
3. Build: `docker compose build`
4. Start: `docker compose up -d`
5. Check logs: `docker compose logs -f`
6. Verify functionality
7. Commit changes

### Moltbot Configuration Changes

1. Modify configuration template
2. Test in development environment first
3. Update secrets in Key Vault if needed
4. Deploy to VM
5. Restart Moltbot container
6. Verify in Discord/messaging platform

## 📊 Cost Optimization Guidelines

- **Always consider:** Will this increase monthly costs?
- **VM sizing:** Start small (B1s/B2s), scale up only if needed
- **Storage:** Use Standard HDD unless performance issues proven
- **Auto-shutdown:** Enable for non-production environments
- **Monitoring:** Use free tier Azure Monitor initially
- **Bandwidth:** Minimize cross-region data transfer
- **Resource cleanup:** Delete unused resources immediately

## 🎯 Testing Guidelines

### Infrastructure Testing

- [ ] `terraform plan` shows expected changes
- [ ] No secrets exposed in plan output
- [ ] All resources have correct tags
- [ ] NSG rules are restrictive (no 0.0.0.0/0 for SSH)
- [ ] Budget alerts configured
- [ ] Managed Identity has correct Key Vault permissions

### Application Testing

- [ ] Moltbot starts without errors
- [ ] Discord bot connects successfully
- [ ] AI agent responds to messages
- [ ] Secrets loaded from Key Vault (not hardcoded)
- [ ] Logging works correctly
- [ ] Auto-shutdown triggers as configured

### Security Testing

- [ ] Cannot SSH from unauthorized IP
- [ ] Key Vault secrets not accessible without Managed Identity
- [ ] Discord bot only responds to allowlisted users
- [ ] No exposed public endpoints (except SSH)
- [ ] Audit logs capture all access attempts

## 🧩 Example Prompts for Copilot

**Infrastructure:**
- "Create Terraform module for Azure Key Vault with Managed Identity access"
- "Add NSG rule to allow SSH only from specific IP address"
- "Configure auto-shutdown schedule for VM (23:00-07:00 daily)"
- "Create budget alert for $20, $50, $80 spending thresholds"

**Application:**
- "Create docker-compose.yml for Moltbot with Pi agent"
- "Write bash script to inject secrets from Key Vault into config"
- "Configure Moltbot for Discord with allowlist authentication"
- "Add cron job to restart Moltbot container daily at 3 AM"

**Security:**
- "Store Discord bot token in Azure Key Vault using Terraform"
- "Configure VM Managed Identity to read Key Vault secrets"
- "Create NSG with least privilege rules for web application"
- "Generate SSH key pair for Azure VM access"

## 🔁 Iteration & Review

### Before Committing Code

- [ ] No secrets in code or comments
- [ ] All Terraform formatted (`terraform fmt`)
- [ ] Documentation updated if architecture changed
- [ ] .gitignore covers sensitive files
- [ ] Commit message is descriptive

### Before Deploying

- [ ] Terraform plan reviewed and approved
- [ ] Cost impact estimated
- [ ] Security checklist passed
- [ ] Backup/rollback plan exists
- [ ] Monitoring/alerting configured

### After Deployment

- [ ] Verify all services running
- [ ] Test core functionality
- [ ] Check security controls active
- [ ] Monitor costs for 24-48 hours
- [ ] Document any issues or learnings

## 📚 Key References

- [Azure Terraform Provider Docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Moltbot GitHub](https://github.com/badlogic/moltbot)
- [Pi Agent GitHub](https://github.com/badlogic/pi-mono)
- [Azure Naming Conventions](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/azure-best-practices/resource-naming)
- [Discord Developer Docs](https://discord.com/developers/docs)
- [Azure Key Vault Best Practices](https://learn.microsoft.com/en-us/azure/key-vault/general/best-practices)

## 🎓 Learning Focus Areas

As an IT architecture student, prioritize understanding:

1. **Infrastructure as Code (IaC)** - Declarative infrastructure, version control, repeatability
2. **Cloud Security** - Zero trust, least privilege, defense in depth
3. **Cost Management** - Right-sizing, monitoring, optimization
4. **Operations** - Deployment pipelines, monitoring, incident response
5. **Architecture Patterns** - Microservices, containerization, managed services

---

**Remember:** This is a learning platform. Mistakes are valuable. Document what you learn. Build incrementally. Security and cost control first, features second.
