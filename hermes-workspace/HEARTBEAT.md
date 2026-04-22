# Heartbeat (agent `main`)

Le gateway demande périodiquement un tour « heartbeat ». Règles strictes :

1. **Lire** ce fichier et `AGENTS.md` si tu dois confirmer le rôle (orchestrateur JSON, pas de conversation).
2. **Ne pas** réinjecter des tâches ou des raisonnements tirés d’anciennes sessions ; ne pas inventer de backlog.
3. Si **aucune** action n’est requise (pas d’échec pipeline, pas de credential à signaler, pas d’alerte workspace), répondre **exactement** :

```text
HEARTBEAT_OK
```

4. Si quelque chose nécessite une attention humaine (workflow n8n en erreur, MCP indisponible, incohérence de config), résumer en **une** phrase factuelle ; sinon `HEARTBEAT_OK`.
