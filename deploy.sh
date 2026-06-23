#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# SocialSync Pro — VPS Deploy Script
# Usage: bash deploy.sh [--update]
# Requires: Docker, Docker Compose
# ─────────────────────────────────────────────────────────────────────────────

set -e

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${BLUE}[deploy]${NC} $1"; }
ok()  { echo -e "${GREEN}[ok]${NC} $1"; }
warn(){ echo -e "${YELLOW}[warn]${NC} $1"; }

# Check Docker
if ! command -v docker &>/dev/null; then
  log "Installing Docker…"
  curl -fsSL https://get.docker.com | sh
  usermod -aG docker "$USER"
fi

if ! command -v docker-compose &>/dev/null && ! docker compose version &>/dev/null 2>&1; then
  log "Installing Docker Compose…"
  curl -SL https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64 -o /usr/local/bin/docker-compose
  chmod +x /usr/local/bin/docker-compose
fi

# Setup .env
if [ ! -f .env ]; then
  warn ".env not found. Copying .env.example — EDIT IT before running again!"
  cp .env.example .env
  echo ""
  echo "  1. Edit .env with your API keys: nano .env"
  echo "  2. Run this script again: bash deploy.sh"
  exit 1
fi

log "Building and starting containers…"
docker compose pull postgres redis 2>/dev/null || true
docker compose build --no-cache
docker compose up -d

log "Waiting for database to be ready…"
sleep 8

log "Running database migrations…"
docker compose exec server node src/db/migrate.js

ok "SocialSync Pro is running!"
echo ""
echo "  API Server:  http://$(curl -s ifconfig.me 2>/dev/null || echo 'YOUR_IP'):4000"
echo "  Frontend:    http://$(curl -s ifconfig.me 2>/dev/null || echo 'YOUR_IP'):3000"
echo "  Health:      http://$(curl -s ifconfig.me 2>/dev/null || echo 'YOUR_IP'):4000/health"
echo ""
echo "  View logs:   docker compose logs -f"
echo "  Stop:        docker compose down"
echo "  Update:      git pull && bash deploy.sh"
