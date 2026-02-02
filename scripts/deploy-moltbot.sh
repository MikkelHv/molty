#!/bin/bash
# Deploy Moltbot Script
# Run this on the VM after setup-vm.sh

set -e

# Configuration
KV_NAME="${1:-}"
DISCORD_USER_ID="${2:-}"
DISCORD_GUILD_ID="${3:-}"

if [ -z "$KV_NAME" ] || [ -z "$DISCORD_USER_ID" ]; then
    echo "❌ Usage: $0 <keyvault-name> <discord-user-id> [discord-guild-id]"
    echo ""
    echo "Get Discord IDs:"
    echo "  1. Enable Developer Mode: Discord Settings → Advanced → Developer Mode"
    echo "  2. Right-click your username → Copy User ID"
    echo "  3. Right-click server name → Copy Server ID (optional)"
    exit 1
fi

echo "🚀 Deploying Moltbot..."

# Create project directory
mkdir -p ~/moltbot
cd ~/moltbot

# Clone Moltbot if not already cloned
if [ ! -d ".git" ]; then
    echo "📥 Cloning Moltbot repository..."
    git clone https://github.com/badlogic/moltbot.git .
fi

# Clone Pi agent if not already cloned
if [ ! -d "../pi-mono" ]; then
    echo "📥 Cloning Pi agent repository..."
    cd ~/
    git clone https://github.com/badlogic/pi-mono.git
    cd pi-mono
    npm install
    npm run build
    cd ~/moltbot
fi

# Fetch Discord token from Key Vault
echo "🔑 Fetching Discord token from Key Vault..."
DISCORD_TOKEN=$(az keyvault secret show \
    --vault-name "$KV_NAME" \
    --name discord-bot-token \
    --query "value" -o tsv)

if [ -z "$DISCORD_TOKEN" ]; then
    echo "❌ Failed to fetch Discord token from Key Vault"
    echo "   Make sure you've stored it with:"
    echo "   az keyvault secret set --vault-name $KV_NAME --name discord-bot-token --value 'YOUR_TOKEN'"
    exit 1
fi

echo "✅ Discord token retrieved"

# Fetch OpenAI API key (optional)
echo "🔑 Fetching OpenAI API key from Key Vault..."
OPENAI_KEY=$(az keyvault secret show \
    --vault-name "$KV_NAME" \
    --name openai-api-key \
    --query "value" -o tsv 2>/dev/null || echo "")

if [ -z "$OPENAI_KEY" ]; then
    echo "⚠️  OpenAI API key not found in Key Vault"
    echo "   You'll need to add it later:"
    echo "   az keyvault secret set --vault-name $KV_NAME --name openai-api-key --value 'YOUR_KEY'"
    OPENAI_KEY="PLACEHOLDER-UPDATE-THIS"
fi

# Create Moltbot configuration
echo "📝 Creating Moltbot configuration..."
cat > config.json5 <<EOF
{
  // Gateway configuration
  gateway: {
    host: "0.0.0.0",
    port: 8080,
    password: "$(openssl rand -base64 32)"
  },

  // Discord channel configuration
  channels: {
    discord: {
      token: "$DISCORD_TOKEN",
      dm: {
        enabled: true,
        allowFrom: ["$DISCORD_USER_ID"]
      }$(if [ ! -z "$DISCORD_GUILD_ID" ]; then echo ",
      guilds: {
        \"$DISCORD_GUILD_ID\": {
          users: [\"$DISCORD_USER_ID\"],
          requireMention: false
        }
      }"; fi)
    }
  },

  // Agent configuration
  agent: {
    type: "pi",
    config: {
      piPath: "/root/pi-mono",
      model: "claude-3-5-sonnet-20241022",
      apiKey: "$OPENAI_KEY"
    }
  },

  // Session configuration
  sessions: {
    main: {
      model: "claude-3-5-sonnet-20241022",
      systemPrompt: "You are a helpful AI assistant for a Danish IT architecture student. Provide clear, concise, and educational responses focused on cloud computing, infrastructure, and software architecture."
    }
  }
}
EOF

echo "✅ Configuration created"

# Create Docker Compose file
echo "📝 Creating Docker Compose configuration..."
cat > docker-compose.yml <<EOF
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
EOF

echo "✅ Docker Compose configured"

# Build and start Moltbot
echo "🐳 Building Docker containers..."
docker compose build

echo "🚀 Starting Moltbot..."
docker compose up -d

# Show logs
echo ""
echo "📋 Showing logs (Ctrl+C to exit, container will keep running):"
echo ""
docker compose logs -f &
LOGS_PID=$!

# Wait 10 seconds then kill log tail
sleep 10
kill $LOGS_PID 2>/dev/null || true

echo ""
echo "✅ Moltbot deployed successfully!"
echo ""
echo "Next steps:"
echo "  1. Open Discord and send a DM to your bot"
echo "  2. Check logs: docker compose logs -f"
echo "  3. Restart: docker compose restart"
echo "  4. Stop: docker compose down"
echo ""
echo "Useful commands:"
echo "  Check status: docker compose ps"
echo "  View logs: docker compose logs -f moltbot"
echo "  Rebuild: docker compose build && docker compose up -d"
