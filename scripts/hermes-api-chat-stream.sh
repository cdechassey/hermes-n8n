#!/usr/bin/env bash
# Appel minimal à l'API OpenAI-compatible du gateway avec stream: true (événements SSE).
# Usage : ./scripts/hermes-api-chat-stream.sh "ta question"
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
set -a
# shellcheck disable=SC1091
[[ -f .env ]] && . .env
set +a
PORT="${HERMES_GATEWAY_PORT:-8642}"
KEY="${API_SERVER_KEY:-change-me-local-hermes-api}"
MSG="${*:-Bonjour, une phrase de réponse.}"

BODY="$(python3 -c "import json,sys; print(json.dumps({'model':'hermes-agent','messages':[{'role':'user','content':sys.argv[1]}],'stream':True}))" "$MSG")"

curl -sS -N "http://127.0.0.1:${PORT}/v1/chat/completions" \
  -H "Authorization: Bearer ${KEY}" \
  -H "Content-Type: application/json" \
  -d "$BODY"

echo ""
