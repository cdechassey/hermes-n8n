#!/usr/bin/env bash
# Suit en parallèle les logs Docker du gateway et les fichiers persistés (data/hermes/logs).
# Dashboard : http://localhost:${HERMES_DASHBOARD_PORT:-9119}
# Arrêt : Ctrl+C
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
set -a
# shellcheck disable=SC1091
[[ -f .env ]] && . .env
set +a
HERMES_DIR="${HERMES_DATA_DIR:-$ROOT/data/hermes}"
case "$HERMES_DIR" in
  /*) ;;
  *) HERMES_DIR="$ROOT/${HERMES_DIR#./}" ;;
esac
LOGDIR="$HERMES_DIR/logs"
mkdir -p "$LOGDIR"
touch "$LOGDIR/agent.log" "$LOGDIR/errors.log" "$LOGDIR/gateway-restart.log" 2>/dev/null || true

DASH="${HERMES_DASHBOARD_PORT:-9119}"
echo "Dashboard Hermes : http://localhost:${DASH}"
echo "Logs Docker (hermes) + fichiers : $LOGDIR/*.log — Ctrl+C pour quitter."
echo ""

cleanup() {
  kill "$DOCKER_LOG_PID" 2>/dev/null || true
  kill "$TAIL_PID" 2>/dev/null || true
}
trap cleanup INT TERM EXIT

docker compose logs -f hermes &
DOCKER_LOG_PID=$!

tail -f "$LOGDIR/agent.log" "$LOGDIR/errors.log" "$LOGDIR/gateway-restart.log" &
TAIL_PID=$!

wait "$TAIL_PID"
