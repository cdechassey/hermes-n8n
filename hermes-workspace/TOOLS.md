# Outils (plan local) — Hermes

## Noms d’outils MCP côté Hermes

Les serveurs MCP enregistrés dans `data/hermes/config.yaml` (`mcp_servers`) se traduisent en outils du type `mcp_<serveur>_<outil>` (tirets / points des noms deviennent des tirets bas, voir [doc Hermes](https://hermes-agent.nousresearch.com/docs/reference/mcp-config-reference)). Ex. serveurs **`datagouv`** et **`n8n_mcp`** (URL n8n Instance MCP : `http://n8n:5678/mcp-server/http` depuis le conteneur Hermes, pas `localhost`).

- **Mise à jour MCP** : [`./scripts/apply-hermes-mcp-servers.sh`](../scripts/apply-hermes-mcp-servers.sh) (fusionne le bloc géré entre `# @hermes-mcp-managed` dans `data/hermes/config.yaml`).

**Si n8n ne répond pas en MCP** : `N8N_MCP_TOKEN` manquant / placeholder — définir le jeton dans `.env` (n8n : Settings → Instance-level MCP), relancer le script, puis `docker compose up -d --force-recreate hermes`.

## n8n

- Pipelines DPE/DVF : webhooks (voir `PIPELINES.md`). Base URL côté **réseau Docker** : `http://n8n:5678`.

## Hermes (Docker)

- **API gateway** (OpenAI-compatible) : `http://localhost:${HERMES_GATEWAY_PORT}/v1` (défaut **8642**). Le compose active `API_SERVER_ENABLED=true` ; appels avec en-tête `Authorization: Bearer $API_SERVER_KEY` (défaut `change-me-local-hermes-api` si non défini dans `.env`). **Dashboard Hermes** (config / sessions / logs) : **HERMES_DASHBOARD_PORT** (défaut **9119**).
- **Chat web** : service **open-webui** → `http://localhost:${OPEN_WEBUI_PORT:-3010}` (même clé que le gateway via `OPENAI_API_KEY` / `API_SERVER_KEY`). Voir [Open WebUI + Hermes](https://hermes-agent.nousresearch.com/docs/user-guide/messaging/open-webui).
- **CLI** dans l’image : `./scripts/hermes` (ex. `./scripts/hermes version`). C’est `docker compose run` sur le service `hermes` en remplaçant `gateway run` par les arguments (ex. `version`) — même volume `data/hermes` que le service `hermes` / `hermes-dashboard`.
- **Conflit de port** (processus hôte + Docker) : `./scripts/diagnose-gateway-port.sh`.

Voir le plan d’ensemble : [PLAN.md](../PLAN.md) à la racine du dépôt.
