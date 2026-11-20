---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : noms de tables confirmés dans l'inventaire (Mehdi) et la matrice d'accès (Kevin)"
owner: Alex
ia: "Structure, rôles et RACI proposés par Claude (Claude Code) à partir du schéma du pipeline et du cahier des charges v1 ; à relire et valider par Alex"
---

# Rôles de gouvernance : assistant IA de service client

Chaque table du pipeline a un seul propriétaire métier, qui décide de qui y accède et combien de temps elle est gardée. L'équipe data exécute, le DPO et le RSSI contrôlent sans décider à la place des métiers. Nérola Énergie, représentée par sa direction, reste responsable de traitement au sens du RGPD.

Les rôles sont des fonctions de l'organisation fictive Nérola Énergie, pas des personnes nommées.

## Les rôles

| Rôle | Tenu par | Mission | Décide | Ne fait pas |
| --- | --- | --- | --- | --- |
| **Responsable de traitement** | Direction générale de Nérola Énergie | Porte la responsabilité RGPD des traitements | Finalités, bases légales, choix d'un sous-traitant, notification à la CNIL | — |
| **Propriétaire des données (data owner)** | Un directeur métier par domaine (tableau suivant) | Répond de ses tables : usage, accès, conservation | Qui accède à ses tables, durée de conservation, ouverture d'un nouvel usage | N'administre pas la base, ne donne pas les droits lui-même |
| **Dépositaire (data steward / équipe data)** | Équipe data | Construit et exploite le pipeline, applique les décisions des propriétaires | Choix techniques internes (format, index, jobs) | Ne décide pas d'un accès ni d'une durée de conservation |
| **DPO** | Délégué à la protection des données | Conseille et contrôle la conformité RGPD ; tient le registre ; point de contact de la CNIL | Rien seul : il rend un avis, que la direction suit ou écarte par écrit | N'est propriétaire d'aucune table (conflit d'intérêts) |
| **RSSI** | Responsable de la sécurité des systèmes d'information | Fixe les règles de sécurité, valide la matrice d'accès, pilote la gestion des incidents | Mesures de sécurité, revue des droits, réponse technique à un incident | Ne lit pas le contenu des conversations pour son travail courant |
| **Responsable ML** | Responsable de l'équipe data / ML | Répond du modèle : choix du LLM, évaluation, jeu d'entraînement | Propose ; ses choix passent par les ADR et la direction | N'accède pas aux données brutes (bronze) |
| **Sous-traitants (art. 28 RGPD)** | Éditeur du SaaS de ticketing, fournisseur du LLM, hébergeur cloud | Traitent les données pour le compte de Nérola, selon le contrat | Rien sur les données : pas de réutilisation, pas de rétention au-delà du contrat | N'entraînent pas leurs modèles sur les conversations |
| **Utilisateurs métiers** | Conseillers, responsable du service client, marketing | Utilisent les sorties gold et le chatbot | — | N'accèdent qu'aux vues nécessaires à leur travail |

## Propriétaire de chaque table

Les noms de tables sont ceux du [schéma du pipeline](01-schema-pipeline.md).

| Table | Propriétaire | Pourquoi lui |
| --- | --- | --- |
| `bronze_chat_messages` | Direction du service client | Les conversations naissent dans son activité |
| `bronze_support_emails` | Direction du service client | Idem |
| `silver_conversations` | Direction du service client | Idem, après masquage |
| `gold_support_quality` | Direction du service client | Indicateurs de son équipe |
| `gold_marketing_export` | Direction du service client | Elle reste propriétaire de ce qui sort de ses conversations ; le marketing est destinataire, pas propriétaire |
| `bronze_crm_clients` | Direction commerciale | Propriétaire du CRM et des contrats |
| `silver_clients_pseudo` | Direction commerciale | Correspondance avec ses contrats |
| `bronze_kb_documents` | Direction juridique | Rédige et valide la FAQ et les CGV |
| `silver_kb_chunks` | Direction juridique | Idem |
| `gold_rag_index` | Direction juridique | Ce que l'assistant peut affirmer au client |
| `gold_training_set` | Responsable ML | Seul usage : l'entraînement ; ouverture soumise à la décision de la direction (RACI) |
| `silver_data_access_log` | RSSI | Preuve de sécurité, base de l'enquête en cas d'incident |

## Qui décide quoi (RACI)

**R** réalise · **A** décide et répond de la décision (un seul par ligne) · **C** consulté avant · **I** informé après

| Décision | Direction | Propriétaire de la table | DPO | RSSI | Responsable ML | Équipe data |
| --- | --- | --- | --- | --- | --- | --- |
| Donner ou retirer l'accès à une table | — | **A** | I | C | — | R |
| Fixer la durée de conservation d'une table | — | **A** | C | I | — | R |
| Ajouter une source ou une colonne au pipeline | — | **A** | C | C | — | R |
| Mettre à jour la FAQ ou les CGV dans le RAG | — | **A** (juridique) | — | — | I | R |
| Ouvrir l'export marketing | I | **A** (service client) | C | C | — | R |
| Réutiliser des conversations pour l'entraînement | **A** | C | C | C | R | R |
| Choisir le LLM et son hébergement (ADR-01) | **A** | I | C | C | R | C |
| Revue périodique des droits | I | R | I | **A** | — | R |
| Qualifier un incident et notifier la CNIL sous 72 h | **A** | I | R | R | I | C |

## Règles de séparation

- **Celui qui décide un accès n'est pas celui qui le donne** : le propriétaire décide, l'équipe data applique le `GRANT`, le RSSI vérifie lors de la revue.
- **Le DPO ne possède aucune table** : il doit pouvoir contrôler et contredire les propriétaires.
- **L'entraînement est une décision de la direction**, pas du responsable ML : c'est une nouvelle finalité, qui exige sa propre base légale (registre, ADR-02).
- **Les sous-traitants n'ont aucun rôle de décision** : leurs obligations (non-réutilisation, non-rétention, localisation UE) sont fixées par contrat.
- **Les comptes techniques** (API, jobs de purge, indexation) ont un propriétaire humain désigné dans la [matrice d'accès](04-matrice-acces.md).

## Options écartées

- **L'équipe data propriétaire de toutes les tables** : elle déciderait de ses propres accès, et aucun métier ne répondrait de l'usage des données.
- **Le DPO propriétaire des données personnelles** : il contrôlerait ses propres décisions.
- **Le marketing propriétaire de `gold_marketing_export`** : il pourrait élargir seul ce qu'il reçoit des conversations.
- **Le responsable ML décidant seul de l'entraînement** : la réutilisation des conversations change la finalité ; elle relève du responsable de traitement.
