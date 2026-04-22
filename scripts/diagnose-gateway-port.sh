#!/usr/bin/env bash
# Conflit de port: gateway Hermes (hôte) vs Docker mappant le même port.
# Symptôme: API ou dashboard inattendus, mauvaise config lue côté hôte.
set -euo pipefail
PORT="${1:-${HERMES_GATEWAY_PORT:-8642}}"
OUT="$(lsof -nP -i "TCP:$PORT" -sTCP:LISTEN 2>/dev/null || true)"
echo "Écoute TCP sur :$PORT :"
if [[ -z "$OUT" ]]; then
  echo "(rien)"
  exit 0
fi
echo "$OUT"
if echo "$OUT" | grep -qE '^(hermes|python|node)'; then
  if echo "$OUT" | grep -qE 'com\.docke|docker|Docker'; then
    echo ""
    echo "Conflit: un processus hôte et Docker écoutent le même $PORT (Hermes / gateway)."
    echo "http://localhost:$PORT peut cibler l’hôte, pas le conteneur (volume data/hermes non utilisé côté hôte)."
    echo "Action: arrêter le service Hermes natif sur ce port, ou changement de HERMES_GATEWAY_PORT."
    exit 1
  fi
fi
exit 0
