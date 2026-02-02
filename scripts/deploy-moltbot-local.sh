#!/bin/bash
# Deploy Moltbot Script - LOCAL VERSION (VirtualBox)
# Run this on the VM after setup-vm-local.sh

set -e

# Configuration
DISCORD_USER_ID="${1:-}"
DISCORD_GUILD_ID="${2:-}"

if [ -z "$DISCORD_USER_ID" ]; then
    echo "❌ Usage: $0 <discord-user-id> [discord-guild-id]"
    echo ""
    echo "Get Discord IDs:"
    echo "  1. Enable Developer Mode: Discord Settings → Advanced → Developer Mode"
    echo "  2. Right-click your username → Copy User ID"
    echo "  3. Right-click server name → Copy Server ID (optional)"
    exit 1
fi

echo "🚀 Deploying Moltbot (Local VirtualBox)..."

# Create project directory
mkdir -p ~/moltbot
cd ~/moltbot

# Check if secrets exist
SECRETS_DIR="$HOME/moltbotAZ/secrets"
if [ ! -f "$SECRETS_DIR/discord-token.txt" ]; then
    echo "❌ Secrets not found at $SECRETS_DIR"
    echo "   Make sure you've copied secrets from shared folder:"
    echo "   mkdir -p ~/moltbotAZ/secrets"
    echo "   cp /media/sf_sharedUbuntu/*.txt ~/moltbotAZ/secrets/"
    echo "   chmod 600 ~/moltbotAZ/secrets/*"
    exit 1
fi

# Read Discord token from local file
echo "🔑 Reading Discord token from local file..."
DISCORD_TOKEN=$(cat "$SECRETS_DIR/discord-token.txt" | tr -d '[:space:]')

if [ -z "$DISCORD_TOKEN" ]; then
    echo "❌ Discord token is empty in $SECRETS_DIR/discord-token.txt"
    exit 1
fi

echo "✅ Discord token loaded"

# Read OpenAI API key
echo "🔑 Reading OpenAI API key from local file..."
if [ -f "$SECRETS_DIR/openai-key.txt" ]; then
    OPENAI_KEY=$(cat "$SECRETS_DIR/openai-key.txt" | tr -d '[:space:]')
    echo "✅ OpenAI API key loaded"
else
    echo "⚠️  OpenAI API key not found at $SECRETS_DIR/openai-key.txt"
    OPENAI_KEY="PLACEHOLDER-UPDATE-THIS"
fi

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
    
    echo "📦 Installing Pi agent dependencies..."
    npm install
    
    echo "🔨 Building Pi agent..."
    npm run build
    
    cd ~/moltbot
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

echo "✅ Docker Compose configuration created"

# Build and start containers
echo "🐳 Building and starting Docker containers..."
docker compose build
docker compose up -d

echo ""
echo "✅ Moltbot deployment complete!"
echo ""
echo "📊 Check status:"
echo "  docker compose ps"
echo ""
echo "📜 View logs:"
echo "  docker compose logs -f"
echo ""
echo "🔄 Restart:"
echo "  docker compose restart"
echo ""
echo "🛑 Stop:"
echo "  docker compose down"
