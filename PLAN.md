# Plan — stack local (Hermes + n8n)

## Objectif

Orchestrer des cas **DPE / DVF / adresse** (opendata, workflows) en combinant **Hermes Agent** (gateway API, MCP) et **n8n** (pipelines HTTP, Instance MCP), sans **OpenClaw** (retiré du dépôt).

## Fichiers de référence

| Fichier | Rôle |
|---------|------|
| [`docker-compose.yml`](docker-compose.yml) | n8n, `hermes` (port **8642**), `hermes-dashboard` (port **9119**) |
| `data/hermes/config.yaml` | Modèle, provider, `mcp_servers` (géré en partie par le script) |
| `data/hermes/SOUL.md` | Persona côté volume Hermes (`/opt/data`) |
| [`hermes-workspace/`](hermes-workspace/) | Règles et docs (AGENTS, TOOLS, PIPELINES) — suivi Git |
| [`n8n/workflows/`](n8n/workflows/) | Exports de workflows (webhooks) |

## Stack

1. **n8n** — HTTP, webhooks, MCP instance si besoin d’outils côté automation.
2. **Hermes** — Image `nousresearch/hermes-agent` ; persistance `HERMES_DATA_DIR` → `/opt/data` (`.env` interne, `config.yaml`, sessions, `SOUL.md`).
3. **Gateway** — `gateway run` + **serveur API** explicite : `API_SERVER_ENABLED=true`, `API_SERVER_HOST=0.0.0.0` (définis dans le compose) pour que l’API OpenAI-compatible écoute sur le port (défaut **8642**). Auth : `API_SERVER_KEY` (Bearer), voir [API Server](https://hermes-agent.nousresearch.com/docs/user-guide/features/api-server). Changer le défaut en production.
4. **Dashboard** — `http://localhost:${HERMES_DASHBOARD_PORT}` (défaut **9119**), s’appuie sur `GATEWAY_HEALTH_URL=http://hermes:8642` entre conteneurs.

## MCP (data.gouv + n8n)

- Fichier : `mcp_servers` dans `data/hermes/config.yaml`, bloc entre `# @hermes-mcp-managed begin` / `end`.
- Script : [`scripts/apply-hermes-mcp-servers.sh`](scripts/apply-hermes-mcp-servers.sh) (lit `N8N_MCP_TOKEN` / `.env`).
- Nommage des outils Hermes : `mcp_<serveur>_<outil>` (tirets des noms de serveur → tirets bas). Ex. serveurs `datagouv`, `n8n_mcp` → outils `mcp_datagouv_…`, `mcp_n8n_mcp_…` (à confirmer côté serveur n8n).

## LLM (migration depuis Ollama Cloud / Kimi)

- Par défaut le dépôt cible `ollama-cloud` + `kimi-k2.5:cloud` + `OLLAMA_API_KEY` — à ajuster selon le catalogue Hermes.
- D’autres fournisseurs : `HERMES_INFERENCE_PROVIDER`, `OPENROUTER_API_KEY`, `ANTHROPIC_API_KEY`, etc. (priorité : variables d’environnement + `config.yaml`).

## Première installation

1. `cp .env.example .env` — renseigner `OLLAMA_API_KEY` (ou autre clé), `N8N_MCP_TOKEN`, `N8N_ENCRYPTION_KEY` (fixe).
2. `./scripts/reset-hermes.sh` — crée `data/hermes/config.yaml` / `SOUL.md` si absents, applique MCP.
3. `docker compose up -d` — démarre n8n, Hermes, dashboard.
4. **Importer les workflows du dépôt dans n8n** : `./scripts/import-n8n-workflows.sh` (les fichiers sous `n8n/workflows/` ne sont pas injectés automatiquement dans la base SQLite du volume `n8n_data`).
5. (Option) Setup interactif Hermes (clés, fournisseurs) : `docker compose run --rm -it hermes` sans sous-commande, selon l’image — voir [user guide](https://hermes-agent.nousresearch.com/docs/user-guide/docker).

## Pipelines n8n

- Contrat HTTP : `POST` `{ "pipeline", "input" }` — détail [`hermes-workspace/PIPELINES.md`](hermes-workspace/PIPELINES.md).
- Mise à jour des exports : ajouter un `.json` dans `n8n/workflows/`, puis relancer `./scripts/import-n8n-workflows.sh` (éviter les doubles imports répétés sans nettoyer l’UI).

## Jalons (état d’intention)

- [x] Stack Docker n8n + Hermes + dashboard.
- [x] MCP data.gouv + n8n sur HTTP dans `config.yaml` (script).
- [x] Webhook pipelines nommé côté export n8n.
- [ ] Enrichir les nœuds n8n (géocodage, DPE, DVF) au-delà du stub.
- [ ] Hardening : ne pas lier 8642/9119 en `0.0.0.0` sur Internet sans reverse-proxy / auth.

## Dépannage

- Conflit de port hôte / Docker (gateway) : [`scripts/diagnose-gateway-port.sh`](scripts/diagnose-gateway-port.sh) (port 8642 par défaut).
- `n8n_mcp` absent : vérifier `N8N_MCP_TOKEN` et `./scripts/apply-hermes-mcp-servers.sh`, puis `docker compose up -d --force-recreate hermes`.
- **n8n — liste de workflows vide** : les exports Git ne sont pas chargés tout seuls — exécuter `./scripts/import-n8n-workflows.sh`. Vérifier aussi l’URL `http://localhost:${N8N_PORT:-5678}` et le bon projet (n8n 2.x) dans l’UI.
- **n8n — « Mismatching encryption keys »** : le volume `n8n_data` a été chiffré avec la **première** valeur de `N8N_ENCRYPTION_KEY` utilisée. Soit remettre la même clé dans `.env` que celle d’origine, soit (perte de données) `docker volume rm <projet>_n8n_data` puis redémarrer (réinitialisation n8n). Le `docker-compose` reste aligné sur l’ancien défaut `openclaw-local-dev-rotate-this-n8n-key-ok` si `.env` laisse `N8N_ENCRYPTION_KEY` vide.
- **Conteneurs orphelins** (`openclaw-*` après migration) : `docker compose down --remove-orphans` puis `docker compose up -d`.
- **Dashboard Hermes** refusant `0.0.0.0` : le service utilise `dashboard --host 0.0.0.0 --insecure` (définition dans le compose) ; ne pas l’ouvrir sur un réseau non fiable.
- **Hermes — `PID file race lost to another gateway instance`** : le compose lance `gateway run --replace` pour remplacer un `gateway.pid` / verrous restants. En dernier recours, arrêter les conteneurs et supprimer `data/hermes/gateway.pid` (une seule gateway par répertoire de données).
