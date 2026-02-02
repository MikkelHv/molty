#!/bin/bash
# VM Setup Script
# Run this on the Azure VM after first SSH connection

set -e

echo "🚀 Starting VM setup for Moltbot..."

# Update system
echo "📦 Updating system packages..."
sudo apt update && sudo apt upgrade -y

# Install Docker
echo "🐳 Installing Docker..."
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
rm get-docker.sh

# Install Docker Compose plugin
echo "🐳 Installing Docker Compose..."
sudo apt install -y docker-compose-plugin

# Install Node.js 22
echo "📦 Installing Node.js 22..."
curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
sudo apt install -y nodejs

# Install Azure CLI
echo "☁️ Installing Azure CLI..."
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# Install useful tools
echo "🔧 Installing additional tools..."
sudo apt install -y git vim htop tmux jq

# Verify installations
echo ""
echo "✅ Installations complete. Verifying versions:"
docker --version
docker compose version
node --version
npm --version
az --version | head -n 1
git --version

# Login with Managed Identity
echo ""
echo "🔐 Logging in with Managed Identity..."
az login --identity

# Test Key Vault access (will fail if KV_NAME not set)
if [ ! -z "$1" ]; then
    KV_NAME="$1"
    echo ""
    echo "🔑 Testing Key Vault access to: $KV_NAME"
    az keyvault secret list --vault-name "$KV_NAME" --query "[].name" -o table || true
else
    echo ""
    echo "⚠️  Skipping Key Vault test (no vault name provided)"
    echo "   Run with: ./setup-vm.sh <keyvault-name>"
fi

echo ""
echo "✅ VM setup complete!"
echo ""
echo "Next steps:"
echo "1. Logout and login again to apply Docker group membership"
echo "2. Clone Moltbot: git clone https://github.com/badlogic/moltbot.git"
echo "3. Clone Pi: git clone https://github.com/badlogic/pi-mono.git"
echo "4. Follow deployment guide in PLAN.md"
