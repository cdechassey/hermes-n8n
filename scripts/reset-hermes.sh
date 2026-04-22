#!/usr/bin/env bash
# Initialise data/hermes (config, SOUL) à partir de config/ ; fusionne mcp n8n + datagouv.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
EX="config/hermes.config.example.yaml"
HERMES_DIR="${HERMES_DATA_DIR:-$ROOT/data/hermes}"
CFG="$HERMES_DIR/config.yaml"
EX_SOUL="hermes-workspace/SOUL.md"
DST_SOUL="$HERMES_DIR/SOUL.md"
BOOT=0
[[ "${1:-}" == "--bootstrap" ]] && BOOT=1

mkdir -p "$HERMES_DIR"
if [[ ! -f "$CFG" ]]; then
  if [[ -f "$EX" ]]; then
    cp "$EX" "$CFG"
    echo "Créé: $CFG (copie de $EX)"
  else
    echo "Manquant: $EX" >&2
    exit 1
  fi
fi
if [[ ! -f "$DST_SOUL" && -f "$EX_SOUL" ]]; then
  cp "$EX_SOUL" "$DST_SOUL"
  echo "Créé: $DST_SOUL"
fi
"$ROOT/scripts/apply-hermes-mcp-servers.sh" || true

if [[ "$BOOT" == 0 ]]; then
  echo "OK. Premier run Docker : docker compose up -d"
  exit 0
fi
# bootstrap : .env minimal si absent
if [[ ! -f .env && -f .env.example ]]; then
  if command -v openssl >/dev/null 2>&1; then
    echo "Création .env depuis .env.example + placeholder…"
    cp .env.example .env
    if ! grep -qE '^N8N_ENCRYPTION_KEY=.' .env 2>/dev/null; then
      k="$(openssl rand -hex 16)"
      uname -s 2>/dev/null | grep -q Darwin && sed -i '' "s/^N8N_ENCRYPTION_KEY=$/N8N_ENCRYPTION_KEY=$k/" .env 2>/dev/null || sed -i "s/^N8N_ENCRYPTION_KEY=$/N8N_ENCRYPTION_KEY=$k/" .env
    fi
  fi
fi
echo "Bootstrap hermes: voir PLAN.md. Interaction complète: docker compose run --rm -it hermes (sans commande = wizard si image le permet)."
