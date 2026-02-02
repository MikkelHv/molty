# AI Agent Development Instructions

**Applies to:** `**/config/*.json5`, `**/scripts/*.sh`, Moltbot customizations

## Moltbot Architecture Understanding

### Message Flow

```
Discord User Message
    ↓
Moltbot Discord Adapter
    ↓
Session Manager (main or group-specific)
    ↓
Pi Agent (RPC mode)
    ↓
LLM (Claude/GPT/etc.)
    ↓
Response + Tool Calls
    ↓
Back through chain to Discord
```

### Session Model

**Direct Messages (DMs):**
- All DMs from allowlisted users → `main` session
- Shared context across all DM conversations
- Use for personal assistant functionality

**Group Channels:**
- Each guild/channel → isolated session
- No context bleeding between groups
- Configure `requireMention: true` to avoid spam

## Configuration Best Practices

### Allowlist Security

**Discord allowlist patterns:**

```json5
{
  channels: {
    discord: {
      // DM Configuration
      dm: {
        enabled: true,
        allowFrom: [
          "123456789012345678",  // Your Discord user ID
          "234567890123456789"   // Trusted friend (optional)
        ]
      },
      
      // Guild (Server) Configuration
      guilds: {
        "987654321098765432": {  // Guild ID
          users: [
            "123456789012345678"  // Only you can interact
          ],
          requireMention: true,    // Must @mention bot
          
          // Optional: specific channel restrictions
          channels: {
            "111222333444555666": { allow: true },  // Only this channel
            "777888999000111222": { allow: false }  // Explicitly deny
          }
        }
      }
    }
  }
}
```

**Get Discord IDs:**
1. Enable Developer Mode: Discord Settings → Advanced → Developer Mode
2. Right-click user/server/channel → Copy ID

### Agent Configuration

**System prompts for different use cases:**

```json5
{
  sessions: {
    main: {
      model: "claude-3-5-sonnet-20241022",
      systemPrompt: `You are a helpful AI assistant specialized in:
- Technology news summarization
- Code review and architecture advice
- Learning resource recommendations

Keep responses concise and actionable. Focus on IT architecture topics.`
    },
    
    // Optional: specialized sessions
    "tech-news": {
      model: "gpt-4-turbo",
      systemPrompt: `You are a tech news analyst. Summarize articles concisely with:
1. Main topic
2. Why it matters
3. Key takeaway
Format as bullet points.`
    }
  }
}
```

### Tool Configuration

**Enable useful Pi agent tools:**

```json5
{
  agent: {
    type: "pi",
    config: {
      piPath: "/root/pi-mono",
      model: "claude-3-5-sonnet-20241022",
      apiKey: "FROM_KEYVAULT",
      
      // Enable tools
      tools: {
        message: true,      // Send messages to channels
        webFetch: true,     // Fetch web content
        webSearch: true,    // Search the web
        imageAnalysis: true, // Analyze images
        // browser: false,  // Puppeteer (expensive, disable initially)
        // tts: false,      // Text-to-speech (not needed)
      }
    }
  }
}
```

### Rate Limiting & Queuing

**Handle multiple concurrent messages:**

```json5
{
  sessions: {
    main: {
      queueMode: "sequential",  // Process one at a time
      // queueMode: "parallel",  // Process simultaneously (costs more)
      maxConcurrent: 1
    }
  }
}
```

## Customization Patterns

### Custom Tools for Moltbot

**Example: RSS feed monitoring tool**

Create `~/moltbot/tools/rss-monitor.ts`:

```typescript
import Parser from 'rss-parser';

export async function fetchRSSFeeds(urls: string[]): Promise<FeedItem[]> {
  const parser = new Parser();
  const items: FeedItem[] = [];
  
  for (const url of urls) {
    const feed = await parser.parseURL(url);
    items.push(...feed.items.slice(0, 5));  // Latest 5 items
  }
  
  return items.sort((a, b) => 
    new Date(b.pubDate) - new Date(a.pubDate)
  );
}
```

**Register tool with Pi agent:**

Modify Pi agent configuration to expose custom tools.

### Scheduled Tasks (Cron)

**Daily tech news digest:**

Create `/etc/cron.d/moltbot-digest`:

```bash
# Send daily digest at 8 AM
0 8 * * * azureuser /home/azureuser/scripts/send-daily-digest.sh
```

**Digest script (`~/scripts/send-daily-digest.sh`):**

```bash
#!/bin/bash
set -e

# Your Discord user ID
USER_ID="123456789012345678"

# Message payload
MESSAGE="Please summarize today's tech news from these sources:
- TechCrunch
- Hacker News
- Azure Blog

Focus on cloud computing and AI."

# Send via Moltbot API (requires Control UI)
curl -X POST http://localhost:8080/api/messages \
  -H "Content-Type: application/json" \
  -d "{
    \"channel\": \"discord\",
    \"userId\": \"$USER_ID\",
    \"message\": \"$MESSAGE\"
  }"
```

### Multi-Channel Routing

**Route different content to different channels:**

```json5
{
  channels: {
    discord: {
      // Personal DMs for private queries
      dm: {
        enabled: true,
        allowFrom: ["YOUR_USER_ID"]
      },
      
      // Public server for sharing with team
      guilds: {
        "TEAM_GUILD_ID": {
          users: ["YOUR_USER_ID", "TEAMMATE_ID"],
          channels: {
            "TECH_NEWS_CHANNEL": { allow: true },
            "GENERAL_CHAT": { allow: false }
          }
        }
      }
    },
    
    // Optional: Add Telegram for mobile notifications
    telegram: {
      token: "FROM_KEYVAULT",
      allowFrom: [123456789]  // Your Telegram user ID
    }
  }
}
```

## Testing Strategies

### Local Testing (Before VM Deployment)

1. **Test config syntax:**
```bash
# JSON5 validator
npm install -g json5
json5 --validate config.json5
```

2. **Test with mock secrets:**
```bash
# Use test Discord bot token locally
export DISCORD_BOT_TOKEN="test-token"
npm run dev
```

3. **Unit test custom tools:**
```typescript
// tools/rss-monitor.test.ts
import { fetchRSSFeeds } from './rss-monitor';

test('fetchRSSFeeds returns latest items', async () => {
  const feeds = await fetchRSSFeeds(['https://hnrss.org/newest']);
  expect(feeds.length).toBeGreaterThan(0);
  expect(feeds[0]).toHaveProperty('title');
});
```

### Production Testing Checklist

- [ ] Send DM to bot → receives response
- [ ] Mention bot in guild → responds only when mentioned
- [ ] Non-allowlisted user → bot ignores
- [ ] Tool calls work (web search, fetch, etc.)
- [ ] Multi-turn conversation maintains context
- [ ] Error handling works (invalid commands, API failures)
- [ ] Rate limiting prevents spam
- [ ] Logs show all interactions

## Debugging

### Check Moltbot Logs

```bash
# Real-time logs
docker compose logs -f moltbot

# Filter for errors
docker compose logs moltbot | grep -i error

# Check specific timeframe
docker compose logs --since 1h moltbot
```

### Common Issues

**Bot not responding:**
1. Check Discord token is valid: `az keyvault secret show --vault-name ... --name discord-bot-token`
2. Verify bot is online in Discord server
3. Check allowlist includes your user ID
4. Review Moltbot logs for errors

**Tool calls failing:**
1. Check API keys in Key Vault (OpenAI, etc.)
2. Verify VM has internet access (outbound HTTPS)
3. Check rate limits on external APIs
4. Review Pi agent logs

**High latency:**
1. Check LLM API response times
2. Consider switching model (GPT-3.5 vs GPT-4)
3. Review VM CPU/memory usage
4. Disable expensive tools (browser automation)

## Performance Optimization

### Model Selection

**Cost vs Quality tradeoff:**

| Model | Cost/1M tokens | Speed | Quality | Use Case |
|-------|----------------|-------|---------|----------|
| GPT-3.5-turbo | $0.50 | Fast | Good | Quick responses, simple tasks |
| GPT-4-turbo | $10 | Medium | Excellent | Complex reasoning |
| Claude 3.5 Sonnet | $3 | Medium | Excellent | Balanced (recommended) |
| Claude 3 Haiku | $0.25 | Very Fast | Good | High-volume simple tasks |

### Caching Strategies

**Use system prompt caching (Claude):**
- Long system prompts cached automatically
- Reduces costs by ~90% for repeated context

**Conversation length management:**
```json5
{
  sessions: {
    main: {
      maxTurns: 20,  // Limit context length
      summarizeAfter: 15  // Summarize history after 15 turns
    }
  }
}
```

## Security Considerations

### Bot Permission Scope

**Minimal Discord permissions:**
- ✅ Send Messages
- ✅ Read Message History
- ✅ Embed Links
- ❌ Administrator (never grant)
- ❌ Manage Server (not needed)
- ❌ Mention Everyone (dangerous)

### Input Validation

**Sanitize user input before processing:**
- Limit message length (prevent abuse)
- Filter out injection attempts
- Rate limit per-user requests
- Log suspicious patterns

### API Key Protection

**Never log secrets:**
```typescript
// BAD
console.log(`Using API key: ${apiKey}`);

// GOOD
console.log('API key loaded successfully');
```

---

**Remember:** Start simple. Test thoroughly. Add complexity incrementally. Monitor costs and usage patterns.
