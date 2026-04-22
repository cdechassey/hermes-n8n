#!/usr/bin/env bash
# Remplace mcp_servers entre # @hermes-mcp-managed … dans data/hermes/config.yaml
# (datagouv + n8n_mcp si N8N_MCP_TOKEN valide).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
export CFG="${HERMES_DATA_DIR:-$ROOT/data/hermes}/config.yaml"
set -a
# shellcheck disable=SC1091
[[ -f .env ]] && . .env
set +a
[[ -f "$CFG" ]] || { echo "Manquant: $CFG — lancez ./scripts/reset-hermes.sh" >&2; exit 1; }

N8N_TOKEN="${N8N_MCP_TOKEN:-}"
N8N_OK=0
if [[ -n "${N8N_TOKEN// }" && "$N8N_TOKEN" != "changeme-after-enabling-mcp" ]]; then
  N8N_OK=1
fi
export N8N_MCP_URL="${N8N_MCP_URL:-http://n8n:5678/mcp-server/http}"
export N8N_OK N8N_TOKEN

export CFG
node <<'NODE'
const fs = require("fs");
const path = process.env.CFG;
const n8nOk = process.env.N8N_OK === "1";
const n8nUrl = process.env.N8N_MCP_URL;
const n8nToken = process.env.N8N_TOKEN || "";
const esc = (s) => {
  s = String(s);
  if (/[\n"\\]/.test(s)) throw new Error("caractere non supporte dans token");
  return JSON.stringify(s);
};
let lines = [
  "# @hermes-mcp-managed begin",
  "mcp_servers:",
  "  datagouv:",
  "    url: " + esc("https://mcp.data.gouv.fr/mcp"),
  "    connect_timeout: 60",
  "    timeout: 120",
  "    tools:",
  "      prompts: false",
];
if (n8nOk) {
  lines = lines.concat([
    "  n8n_mcp:",
    "    url: " + esc(n8nUrl),
    "    connect_timeout: 30",
    "    timeout: 120",
    "    tools:",
    "      prompts: false",
    "      resources: false",
    "    headers:",
    "      Authorization: " + esc("Bearer " + n8nToken),
  ]);
}
lines.push("# @hermes-mcp-managed end");
const block = lines.join("\n");
let s = fs.readFileSync(path, "utf8");
const re = /# @hermes-mcp-managed begin\n[\s\S]*?\n# @hermes-mcp-managed end/;
if (!re.test(s)) {
  console.error("Marqueurs # @hermes-mcp-managed … absents de", path);
  process.exit(1);
}
s = s.replace(re, block);
if (!s.endsWith("\n")) s += "\n";
fs.writeFileSync(path, s);
NODE

echo "OK: mcp_servers → $CFG. Puis: docker compose up -d --force-recreate hermes"
