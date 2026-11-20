---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : base légale de chaque traitement fixée dans le registre (S3-02), choix du LLM tranché (ADR-01) et durée de conservation du SaaS de ticketing confirmée par contrat"
owner: Mehdi
ia: "Règle de purge proposée par Claude (Claude Code) à la demande de Mehdi, à partir de l'inventaire, du cahier des charges v1 et des repères publics de la CNIL ; durées et références à vérifier et valider par Mehdi"
---

# Règle de purge

Chaque donnée a une durée fixée par sa finalité ; au-delà, elle est supprimée automatiquement, y compris dans les sauvegardes. Le texte des clients ne vit pas plus de **30 jours en bronze** et **6 mois en silver** ; seuls des agrégats sans donnée personnelle sont gardés plus longtemps.

Noms de tables et niveaux : voir l'[inventaire](02-inventaire.md).

## 1. La règle en une phrase par couche

- **Bronze** : 30 jours après l'ingestion, sans exception. C'est un tampon technique pour rejouer un traitement, pas une archive.
- **Silver** : 6 mois après la conversation pour les conversations ; 1 an pour le journal d'accès.
- **Gold** : les agrégats anonymes durent 2 à 3 ans ; le jeu d'entraînement, 12 mois au plus, et chaque exemple sort dès que le client s'y oppose.
- **Partout** : une demande d'effacement ou d'opposition est traitée dans le mois, et la suppression atteint les sauvegardes en 35 jours au plus.

## 2. Durées par table

| Table | Niv. | Durée | Point de départ | Justification | Action à échéance |
| --- | --- | --- | --- | --- | --- |
| `bronze_chat_messages` | C3 | **30 jours** | `ingestion_utc` | Rejouer le masquage ou le chargement en cas d'erreur ; au-delà, silver suffit | Suppression de la ligne |
| `bronze_support_emails` | C3 | **30 jours** | `ingestion_utc` | Idem | Suppression de la ligne |
| `bronze_crm_clients` | C3 | **Remplacée à chaque extraction, 30 jours au plus** | `extraction_utc` | Seul l'extrait courant sert au rattachement | Suppression de l'extrait précédent |
| `bronze_kb_documents` | C0 | **En vigueur + 1 an** | `date_retrait` | Savoir quelle version des CGV a servi à une réponse en cas de contestation | Suppression |
| `silver_conversations` | C3 | **6 mois** | `horodatage_utc` | Suivi de la qualité et analyse des transferts sur un semestre ; aligné sur le repère CNIL de 6 mois pour les enregistrements de conversations du service client | Suppression de la ligne entière |
| `silver_clients_pseudo` | C3 | **Fin du contrat** | Résiliation du contrat | Le rattachement n'a plus de finalité quand le client part | Suppression ; les conversations restantes ne sont plus rattachables |
| `silver_kb_chunks` | C0 | **Version en vigueur** | Nouvelle version du document | Recalculé à chaque version | Remplacement |
| `silver_data_access_log` | C2 | **1 an** | `timestamp` | Enquêter sur un incident découvert tardivement ; dans la fourchette de 6 mois à 1 an recommandée par la CNIL pour la journalisation | Suppression ; une ligne liée à un incident ouvert est gelée jusqu'à sa clôture |
| `gold_rag_index` | C0 | **Version en vigueur** | Nouvelle version du document | Une réponse ne doit pas citer une CGV périmée | Réindexation |
| `gold_support_quality` | C1 | **3 ans** | `semaine` | Comparer les années ; agrégats avec seuil de 5, sans donnée personnelle | Suppression |
| `gold_training_set` | C3 | **12 mois au plus** | `date_extraction` | Un jeu est construit pour un entraînement, puis renouvelé ; ne pas accumuler les conversations | Suppression ; retrait immédiat d'un exemple sur opposition |
| `gold_marketing_export` | C1 | **2 ans** | `mois` | Comparer une année sur l'autre ; agrégats avec seuil de 10 | Suppression |

## 3. Hors de l'entrepôt

| Où | Durée | Comment on l'obtient |
| --- | --- | --- |
| SaaS de ticketing (texte avant masquage) | **6 mois après la clôture du ticket**, comme silver | Paramètre de rétention de l'éditeur + clause du contrat ; à vérifier avec Alex |
| Fournisseur du LLM (prompts, réponses) | **Aucune conservation** | Clause de non-rétention et de non-réutilisation (ADR-01) ; une conservation de 30 jours pour la détection d'abus serait une option à refuser ou à justifier |
| Journaux applicatifs de l'API | **30 jours** | Rotation des journaux ; aucun texte de message n'y est écrit |
| Sauvegardes de l'entrepôt | **35 jours** | Expiration automatique : une ligne purgée disparaît des sauvegardes en 35 jours au plus |
| Clé HMAC (KMS) | **Tant qu'elle sert**, ancienne version détruite 6 mois après rotation | Après destruction, les anciens pseudonymes ne sont plus recalculables |

## 4. Droits des personnes

| Demande | Effet dans le pipeline | Délai |
| --- | --- | --- |
| Effacement (art. 17) | Suppression des lignes du client dans `silver_conversations`, `gold_training_set` et `silver_clients_pseudo`, retrouvées par `client_pseudo` ; demande transmise à l'éditeur du ticketing | 1 mois (art. 12.3) |
| Opposition à la réutilisation (art. 21) | `consentement_entrainement` passe à `non` ; l'exemple sort de `gold_training_set` | 1 mois |
| Accès (art. 15) | Extraction des conversations du client depuis silver et le ticketing | 1 mois |

Un client non connecté n'a pas de `client_pseudo` : ses conversations ne sont pas retrouvables, mais elles disparaissent à 6 mois comme les autres.

**Limite connue : un modèle déjà entraîné.** Retirer un exemple du jeu ne le retire pas d'un modèle déjà entraîné sur ce jeu. Les options (ne pas entraîner sur les conversations, masquer avant l'entraînement, réentraîner à chaque renouvellement du jeu) sont tranchées dans l'ADR-02.

## 5. Mise en œuvre et contrôle

**Mécanisme.** Un job planifié, chaque nuit, sous un compte de service dédié `svc_purge` qui n'a que le droit `DELETE` sur les tables concernées. Chaque exécution est inscrite dans `silver_data_access_log` (action `DELETE`, table, nombre de lignes). Le script sera `sql/04_purge.sql` (C-13). Exemple pour PostgreSQL :

```sql
-- Bronze : 30 jours après l'ingestion
DELETE FROM bronze_chat_messages
WHERE ingestion_utc < now() - INTERVAL '30 days';

-- Silver : 6 mois après la conversation
DELETE FROM silver_conversations
WHERE horodatage_utc < now() - INTERVAL '6 months';
```

**Contrôle.** Chaque mois, le DPO (ou son délégué) lance la requête suivante : toute valeur différente de 0 est un écart, à corriger et à noter.

```sql
SELECT 'bronze_chat_messages' AS table_name, COUNT(*) AS lignes_hors_delai
FROM bronze_chat_messages   WHERE ingestion_utc  < now() - INTERVAL '31 days'
UNION ALL
SELECT 'silver_conversations', COUNT(*)
FROM silver_conversations   WHERE horodatage_utc < now() - INTERVAL '6 months 1 day'
UNION ALL
SELECT 'silver_data_access_log', COUNT(*)
FROM silver_data_access_log WHERE "timestamp"    < now() - INTERVAL '1 year 1 day';
```

**Qui décide.** Le DPO valide les durées ; l'équipe data maintient le job ; le RSSI est alerté si le job échoue deux nuits de suite. Une durée ne change que par une mise à jour de ce document et du registre des traitements.

## 6. Options écartées

- **Garder les conversations sans limite « pour améliorer le modèle plus tard »** : finalité trop vague, contraire au principe de limitation de la conservation (art. 5.1.e).
- **Garder silver 3 ans, comme les agrégats** : l'analyse de la qualité n'a pas besoin du texte au-delà d'un semestre ; les agrégats gold prennent le relais.
- **Anonymiser silver à 6 mois au lieu de le supprimer** (garder le motif et la note sans pseudonyme) : le texte libre reste réidentifiable ; les agrégats gold couvrent déjà ce besoin.
- **Bronze à 7 jours** : trop court pour rejouer un traitement après un incident découvert en fin de mois.
- **Purge manuelle** : elle dépend de la mémoire de quelqu'un ; le job planifié se contrôle et laisse une trace.
- **Purger l'entrepôt sans toucher aux sauvegardes** : la donnée « supprimée » resterait restaurable indéfiniment.
