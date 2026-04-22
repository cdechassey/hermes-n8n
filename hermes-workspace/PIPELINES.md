# Pipelines métier (n8n)

Les automations **nommées** connues de l’orchestrateur sont exécutées côté **n8n** (workflow `pipelines_dpe_dvf`, webhook path `pipelines`, id d’export `hermes-pipelines`).

## Appel HTTP (référence)

- **Hôte (machine dev)** : `http://localhost:5678` (voir `WEBHOOK_URL` dans `.env`).
- **Hôte (conteneur Hermes / même réseau Docker)** : `http://n8n:5678`.
- **Méthode** : `POST`, corps JSON minimal :

```json
{
  "pipeline": "extract_address",
  "input": { }
}
```

L’URL exacte du webhook (test / production) est indiquée dans n8n sur le nœud **Webhook** après import.

## Pipelines

| `pipeline`       | Rôle (cible)                          | `input` (exemple) |
|------------------|----------------------------------------|-------------------|
| `extract_address` | extraire / normaliser une adresse     | `{ "address": "…" }` ou `{ "url": "…" }` |
| `enrich_dpe`     | enrichissement étiquette DPE           | `{ "location": { … } }` (affiner quand le workflow est complété) |
| `score_dvf`      | score / comparaison type DVF           | `{ "criteria": { … } }` (affiner quand le workflow est complété) |

Tant que le workflow n8n est un **stub** (nœud Code de routage), la réponse documente l’intention ; remplacer les nœuds par les appels HTTP / APIs réels dans n8n, pas dans le modèle.

## Erreurs attendues côté routeur

- Pipeline inconnu : `{ "ok": false, "error": "invalid_pipeline", "allowed": [ … ] }` — l’orchestrateur ne doit **pas** contournement en prose ; corriger le nom ou étendre n8n.
