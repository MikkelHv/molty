# 🚀 Quick Start Guide - Lokal VirtualBox Deployment

## ✅ Forberedelse (DONE)

- [x] Ubuntu VM kørt i VirtualBox (4 GB RAM, 2 CPU cores)
- [x] Shared folder oprettet: `C:\Users\Mikkel\Desktop\sharedUbuntu` (auto-mount, read-only)
- [x] Scripts og secrets kopieret til shared folder
- [x] VSCode installeret i VM

## 📋 Step-by-Step Guide

### STEP 1: Kopier filer fra shared folder til VM

I Ubuntu VM terminal:

```bash
# Find shared folder mount point
ls /media/

# Typisk sti: /media/sf_sharedUbuntu
# Hvis ikke synlig, installer Guest Additions først (se STEP 1b)

# Opret projektmapper
mkdir -p ~/moltbotAZ/secrets
mkdir -p ~/moltbotAZ/scripts

# Kopier secrets (VIGTIGT: sikker placering)
cp /media/sf_sharedUbuntu/discord-token.txt ~/moltbotAZ/secrets/
cp /media/sf_sharedUbuntu/openai-key.txt ~/moltbotAZ/secrets/

# Sæt restriktive permissions (kun du kan læse)
chmod 600 ~/moltbotAZ/secrets/*

# Kopier scripts
cp /media/sf_sharedUbuntu/setup-vm-local.sh ~/moltbotAZ/scripts/
cp /media/sf_sharedUbuntu/deploy-moltbot-local.sh ~/moltbotAZ/scripts/

# Gør scripts eksekverbare
chmod +x ~/moltbotAZ/scripts/*.sh
```

### STEP 1b: Installer Guest Additions (hvis shared folder ikke findes)

```bash
sudo apt update
sudo apt install -y virtualbox-guest-utils virtualbox-guest-dkms

# Tilføj bruger til vboxsf gruppe
sudo usermod -aG vboxsf $USER

# Log ud og ind igen for at aktivere gruppe
exit
```

### STEP 2: Kør VM setup script

```bash
cd ~/moltbotAZ/scripts
./setup-vm-local.sh
```

Dette installerer:
- Docker + Docker Compose
- Node.js 22
- Git, vim, htop, tmux, jq
- VirtualBox Guest Additions

**VIGTIGT:** Efter scriptet er færdigt, log ud og ind igen:
```bash
exit
# Login igen via SSH eller terminal
```

### STEP 3: Få din Discord User ID

1. Åbn Discord på Windows/browser
2. Gå til **Settings → Advanced**
3. Aktiver **Developer Mode**
4. Højreklik på dit brugernavn (i en chat eller medlemsliste)
5. Klik **Copy User ID**
6. Gem dette ID (f.eks. `146651642768628543`)

**VALGFRIT:** Hvis du vil bruge botten i en Discord server (ikke kun DM):
- Højreklik på server-navnet → **Copy Server ID** (Discord Guild ID)

### STEP 4: Deploy Moltbot

```bash
cd ~/moltbotAZ/scripts

# Kun DM (direkte beskeder):
./deploy-moltbot-local.sh YOUR_DISCORD_USER_ID

# Med server support (erstat GUILD_ID med din server ID):
./deploy-moltbot-local.sh YOUR_DISCORD_USER_ID YOUR_DISCORD_GUILD_ID
```

Scriptet vil:
1. Clone Moltbot repository
2. Clone Pi agent repository
3. Bygge Pi agent
4. Generere config.json5 med dine secrets
5. Oprette docker-compose.yml
6. Bygge og starte Docker containers

### STEP 5: Verificer at Moltbot kører

```bash
# Tjek container status
docker compose ps

# Se logs (bør vise Discord connection)
cd ~/moltbot
docker compose logs -f

# Forventede logs:
# ✅ "Connected to Discord as YourBot#1234"
# ✅ "Pi agent initialized"
# ✅ "Listening on 0.0.0.0:8080"
```

**Tryk Ctrl+C for at stoppe log-visning (container kører stadig)**

### STEP 6: Test botten i Discord

1. Åbn Discord
2. Send en DM til din bot: `Hello!`
3. Botten skal svare gennem Pi agent/Claude

**Hvis i Discord server:**
- Tag botten: `@YourBot what is cloud computing?`

## 🔧 Nyttige kommandoer

```bash
# Gå til Moltbot mappe
cd ~/moltbot

# Se container status
docker compose ps

# Se logs (live)
docker compose logs -f

# Genstart container
docker compose restart

# Stop container
docker compose down

# Start container igen
docker compose up -d

# Rebuild efter config ændringer
docker compose down
docker compose build
docker compose up -d
```

## 🔐 Sikkerhed efter deployment

### VIGTIGT: Deaktiver shared folder

Efter succesfuld deployment:

1. Sluk VM: `sudo shutdown now`
2. Åbn VirtualBox → Right-click VM → **Settings**
3. Gå til **Shared Folders**
4. Vælg `sharedUbuntu` → Klik **Remove** (minus ikon)
5. Klik **OK**
6. Start VM igen

**Hvorfor?** Eliminerer angrebsvektor - VM kan ikke længere læse Windows-filer.

### Verificer secrets er sikre

```bash
# Tjek permissions (skal være -rw-------)
ls -la ~/moltbotAZ/secrets/

# Output skal vise:
# -rw------- 1 youruser youruser ... discord-token.txt
# -rw------- 1 youruser youruser ... openai-key.txt
```

## 🐛 Troubleshooting

### Shared folder ikke synlig

```bash
# Tjek om vboxsf kernel modul er loadet
lsmod | grep vboxsf

# Hvis intet output:
sudo modprobe vboxsf

# Tjek om bruger er i vboxsf gruppe
groups

# Hvis ikke:
sudo usermod -aG vboxsf $USER
exit  # Log ud og ind igen
```

### Docker permission denied

```bash
# Tilføj bruger til docker gruppe
sudo usermod -aG docker $USER
exit  # Log ud og ind igen
```

### Pi agent build fejler

```bash
cd ~/pi-mono
npm install
npm run build

# Hvis fejl, tjek Node.js version (skal være 22.x)
node --version
```

### Discord bot forbinder ikke

```bash
# Tjek config.json5 for korrekt token
cat ~/moltbot/config.json5

# Tjek Docker logs for fejl
cd ~/moltbot
docker compose logs moltbot

# Generer ny Discord token hvis nødvendigt:
# https://discord.com/developers/applications
```

### OpenAI API fejler

```bash
# Verificer OpenAI key er korrekt
cat ~/moltbotAZ/secrets/openai-key.txt

# Update config.json5 med korrekt key
nano ~/moltbot/config.json5

# Genstart container
docker compose restart
```

## 📊 Monitoring

### Tjek ressourceforbrug

```bash
# Docker container stats
docker stats

# System ressourcer
htop

# Disk forbrug
df -h

# Docker images størrelse
docker images
```

## 🎯 Næste skridt

Efter succesfuld lokal test:

1. **Lær Moltbot features** - Test forskellige AI prompts, session isolation
2. **Fix Terraform fejl** - Nu hvor du forstår opsætningen, debug Azure deployment
3. **Deploy til Azure** - Når klar, brug oprindelige scripts med Key Vault
4. **Tilpas Pi agent** - Udforsk custom tools og capabilities
5. **Security audit** - Gennemgå PLAN.md security checklist

## 📚 Referencer

- [Moltbot GitHub](https://github.com/badlogic/moltbot)
- [Pi Agent GitHub](https://github.com/badlogic/pi-mono)
- [Discord Developer Docs](https://discord.com/developers/docs)
- [Docker Compose Reference](https://docs.docker.com/compose/)

---

**Questions?** Tjek PLAN.md eller spørg i Discord!
