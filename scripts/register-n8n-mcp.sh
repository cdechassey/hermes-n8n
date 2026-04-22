#!/usr/bin/env bash
# Enregistre n8n MCP + data.gouv dans data/hermes/config.yaml (requiert N8N_MCP_TOKEN valide pour n8n).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
set -a
# shellcheck disable=SC1091
[[ -f "$ROOT/.env" ]] && . "$ROOT/.env"
set +a
N8N_TOKEN="${N8N_MCP_TOKEN:-}"
if [[ -z "${N8N_TOKEN// }" || "$N8N_TOKEN" == "changeme-after-enabling-mcp" ]]; then
  echo "Définissez N8N_MCP_TOKEN dans .env (n8n → Instance-level MCP) puis relancez." >&2
  exit 1
fi
exec "$ROOT/scripts/apply-hermes-mcp-servers.sh"
