#!/usr/bin/env bash
# Importe les JSON du dépôt (n8n/workflows/) dans la base de l’instance Docker.
# À relancer après ajout d’un export ; en cas de doublon, supprimer les workflows en trop dans l’UI n8n.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
if ! docker compose ps n8n --status running -q 2>/dev/null | grep -q .; then
  echo "Démarrez n8n : docker compose up -d n8n" >&2
  exit 1
fi
exec docker compose exec n8n n8n import:workflow --separate --input=/import-workflows
