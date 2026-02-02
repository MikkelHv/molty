#!/bin/bash
# VM Setup Script - LOCAL VERSION (VirtualBox)
# Run this on Ubuntu VM after first boot

set -e

echo "🚀 Starting VM setup for Moltbot (Local VirtualBox)..."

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

# Install useful tools
echo "🔧 Installing additional tools..."
sudo apt install -y git vim htop tmux jq

# Install VirtualBox Guest Additions (for shared folders)
echo "📦 Installing VirtualBox Guest Additions..."
sudo apt install -y virtualbox-guest-utils virtualbox-guest-dkms

# Add user to vboxsf group for shared folder access
echo "👤 Adding user to vboxsf group..."
sudo usermod -aG vboxsf $USER

# Verify installations
echo ""
echo "✅ Installations complete. Verifying versions:"
docker --version
docker compose version
node --version
npm --version
git --version

echo ""
echo "✅ VM setup complete!"
echo ""
echo "⚠️  IMPORTANT: You MUST logout and login again for group changes to take effect!"
echo ""
echo "Next steps:"
echo "1. Logout: exit or Ctrl+D"
echo "2. Login again"
echo "3. Run: ./deploy-moltbot-local.sh <your-discord-user-id> [discord-guild-id]"
