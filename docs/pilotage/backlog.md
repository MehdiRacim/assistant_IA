---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : sujet validé par l'enseignant et répartition confirmée par Alex, Mehdi et Kevin"
owner: à attribuer
ia: "Backlog proposé par Claude (Claude Code) à partir de sujets.md, plan-projet-6.md et cahier-des-charges-v1.md ; priorités et répartition à valider par le groupe"
---

# Backlog priorisé : projet 6, assistant IA de service client

Groupe de 3 · Rôles : **A : Alex** (architecture et hébergement) · **B : Mehdi** (données et conformité) · **C : Kevin** (accès, risques et incident)

## Légende

| Priorité | Sens |
| --- | --- |
| **P0** | Livrable attendu par l'enseignant à cette séance : bloquant |
| **P1** | Préparation ou pièce qui alimente un P0 suivant |
| **P2** | Confort, relecture, amélioration si le temps le permet |

Statuts : `à faire` · `en cours` · `relecture` · `fait`

Le sujet n'exige aucun code : le dossier se construit sur papier. Les livrables techniques (section « Livrables techniques ») servent la démonstration de la v1 et illustrent le dossier ; ils sont donc au plus **P1** et ne passent jamais avant un P0 du dossier.

---

## Séance 1 : vendredi 20 novembre, matin

| Id | Livrable | Fichier | Owner | Prio | Dépend de | Statut |
| --- | --- | --- | --- | --- | --- | --- |
| S1-01 | Valider le sujet et le contexte avec l'enseignant (nom, secteur, 4 sorties gold) | — | Tous | P0 | — | à faire |
| S1-02 | Fiche projet (contexte, métiers, outils) | `docs/livrables/00-fiche-projet.md` | Mehdi | P0 | S1-01 | relecture |
| S1-03 | Schéma du pipeline (Mermaid, bronze → silver → gold) | `docs/livrables/01-schema-pipeline.md` + `.mmd` | Alex | P0 | S1-01 | relecture |
| S1-04 | Liste des comptes et rôles techniques | brouillon pour `docs/livrables/04-matrice-acces.md` | Kevin | P1 | S1-03 | à faire |
| S1-05 | Demander la ressource sur la sécurité des pipelines d'IA | — | Kevin | P1 | — | à faire |
| S1-06 | Relire et valider les cahiers des charges v1 | `docs/specs/cahier-des-charges-v1.md` | Tous | P2 | — | relecture |

## Séance 2 : vendredi 20 novembre, après-midi

| Id | Livrable | Fichier | Owner | Prio | Dépend de | Statut |
| --- | --- | --- | --- | --- | --- | --- |
| S2-01 | Inventaire et classification, table par table et colonne par colonne | `docs/livrables/02-inventaire.md` | Mehdi | P0 | S1-03 | relecture |
| S2-02 | Rôles de gouvernance (propriétaire des données, DPO, RSSI, responsable ML) | `docs/livrables/03-roles.md` | Alex | P0 | S1-02 | relecture |
| S2-03 | Matrice d'accès | `docs/livrables/04-matrice-acces.md` | Kevin | P0 | S1-04, S2-01 | à faire |
| S2-04 | Règle de revue des droits (qui vérifie, à quelle fréquence) | `docs/livrables/04-matrice-acces.md` | Kevin | P0 | S2-03 | à faire |
| S2-05 | Règle de purge (bronze 30 j, silver, jeu d'entraînement, gold) | `docs/livrables/05-purge.md` | Mehdi | P0 | S2-01 | relecture |
| S2-06 | Synchro de 10 min : mêmes noms de tables et de colonnes dans le schéma, l'inventaire et la matrice | — | Tous | P1 | S2-01, S2-03 | à faire |

## Séance 3 : lundi 7 décembre

| Id | Livrable | Fichier | Owner | Prio | Dépend de | Statut |
| --- | --- | --- | --- | --- | --- | --- |
| S3-01 | Note de choix d'hébergement : LLM US par API, LLM UE (SecNumCloud ou non), auto-hébergé ; tableau comparatif et options écartées | `docs/livrables/07-hebergement.md` | Alex | P0 | S1-03 | à faire |
| S3-02 | Extrait du registre des traitements : « répondre au client » et « améliorer le modèle » (base légale, durée, destinataires) | `docs/livrables/06-registre.md` | Mehdi | P0 | S2-01, S2-05 | relecture |
| S3-03 | Premières menaces (scénarios IA) | brouillon pour `docs/livrables/08-risques.md` | Kevin | P1 | S1-05 | en cours |
| S3-04 | Requêtes SQL types pour l'incident (qui, quoi, quand, d'où, en UTC) | `sql/enquete/requetes_incident.sql` | Kevin | P1 | S2-03 | relecture |

## Séance 4 : mardi 8 décembre

| Id | Livrable | Fichier | Owner | Prio | Dépend de | Statut |
| --- | --- | --- | --- | --- | --- | --- |
| S4-01 | Analyse de risques allégée : injection de prompt, mémorisation, fuite via le RAG, accès d'un prestataire, export marketing | `docs/livrables/08-risques.md` | Kevin | P0 | S3-03 | à faire |
| S4-02 | Exigences dérivées des risques : masquage, rétention, opt-out, clause de non-réutilisation chez le fournisseur | `docs/livrables/09-exigences.md` | Mehdi | P0 | S4-01 | relecture |
| S4-03 | ADR-01 : où tourne le LLM | `docs/livrables/10-adr-01.md` | Alex | P0 | S3-01 | à faire |
| S4-04 | ADR-02 : masquage avant l'entraînement, ou pas d'entraînement sur les conversations | `docs/livrables/11-adr-02.md` | Alex | P0 | S3-02, S4-01 | à faire |
| S4-05 | Mettre à jour les cahiers des charges v1 (choix du LLM, durées de rétention) | `docs/specs/cahier-des-charges-v1.md` | Alex | P2 | S4-03, S2-05 | à faire |

## Séance 5 : vendredi 11 décembre, matin (incident)

| Id | Livrable | Fichier | Owner | Prio | Dépend de | Statut |
| --- | --- | --- | --- | --- | --- | --- |
| S5-01 | Requêtes SQL d'enquête sur les journaux d'accès (lead) | `sql/enquete/requetes_incident.sql`, `docs/livrables/12-incident.md` | Kevin | P0 | S3-04 | en cours |
| S5-02 | Chronologie et périmètre technique de l'incident | `docs/livrables/12-incident.md` | Alex | P0 | S5-01 | à faire |
| S5-03 | Qualification RGPD : violation ou non, notification CNIL sous 72 h, information des personnes | `docs/livrables/12-incident.md` | Mehdi | P0 | S5-01, S2-01 | à faire |
| S5-04 | Note pour la direction (actions de la première heure) | `docs/livrables/12-incident.md` | Mehdi (plume), tous | P0 | S5-02, S5-03 | à faire |

## Séance 6 : vendredi 11 décembre, après-midi (remise)

| Id | Livrable | Fichier | Owner | Prio | Dépend de | Statut |
| --- | --- | --- | --- | --- | --- | --- |
| S6-01 | Sections architecture et hébergement du rapport final | `docs/rapport/` | Alex | P0 | S3-01, S4-03, S4-04 | à faire |
| S6-02 | Sections données, légal et conservation du rapport final | `docs/rapport/` | Mehdi | P0 | S2-01, S3-02, S4-02 | à faire |
| S6-03 | Sections accès, risques et incident du rapport final | `docs/rapport/` | Kevin | P0 | S2-03, S4-01, S5-01 | à faire |
| S6-04 | Intégration et harmonisation du rapport final (PDF) | `docs/rapport/` | Mehdi | P0 | S6-01 à S6-03 | à faire |
| S6-05 | Remise du dossier (dépôt Git ou `.zip`) | — | Tous | P0 | toutes les pièces | à faire |
| S6-06 | Réviser toutes les pièces pour l'examen individuel (savoir justifier chaque choix) | — | Tous | P0 | — | à faire |

## Tâches transverses (chaque pièce)

| Id | Règle | Owner | Prio |
| --- | --- | --- | --- |
| T-01 | En-tête YAML complet sur chaque fichier (`audience`, `maturity`, `owner`, ligne `ia` honnête) | L'auteur de la pièce | P0 |
| T-02 | Une liste des options écartées dans chaque fiche | L'auteur de la pièce | P0 |
| T-03 | Aucune donnée réelle, uniquement des lignes fictives | Tous | P0 |
| T-04 | Relecture croisée de chaque pièce par un autre membre avant la séance | Tous | P1 |
| T-05 | Synchro de 10 min en début et en fin de séance | Tous | P1 |

---

## Livrables techniques (code de la v1)

Ils mettent en œuvre le [cahier des charges v1](../specs/cahier-des-charges-v1.md) ; la colonne « CdC » renvoie à ses fonctionnalités (F) et règles (R). Chaque profil code la partie qui prouve ses pièces du dossier : Alex l'architecture, Mehdi le masquage et la rétention, Kevin les accès, les garde-fous et les journaux.

### Arborescence proposée

```
src/
├── api/            FastAPI : orchestration du flux (Alex)
├── masquage/       Presidio + regex FR, pseudonymisation HMAC (Mehdi)
├── classement/     motif + règles de transfert R1 à R5 (Kevin)
├── rag/            indexation et recherche FAQ/CGV (Alex)
├── llm/            client LLM interchangeable selon l'ADR-01 (Alex)
└── garde_fous/     filtre de sortie, anti-injection (Kevin)
sql/
├── 01_schema.sql   tables bronze, silver, gold (Mehdi)
├── 02_roles.sql    rôles, GRANT, vues filtrées (Kevin)
├── 03_audit.sql    journal d'accès aux données (Kevin)
├── 04_purge.sql    purge selon 05-purge.md (Mehdi)
└── 05_gold.sql     agrégats du tableau de bord (Kevin)
data/               CSV fictif, FAQ et CGV fictives
tests/              masquage, règles, injection, recette
docs/               dossier, specs, pilotage, rapport (voir docs/README.md)
docker-compose.yml  API + PostgreSQL/pgvector
```

### Backlog technique

| Id | Livrable | Fichier | Owner | Prio | CdC | Dépend de | Quand | Statut |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| C-01 | Squelette du dépôt : FastAPI, `docker-compose` avec PostgreSQL + pgvector, README de lancement | `src/api/`, `docker-compose.yml` | Alex | P1 | — | S1-03 | 20 nov. après-midi | à faire |
| C-02 | Schéma SQL bronze, silver, gold reprenant les 13 colonnes du data stamp | `sql/01_schema.sql` | Mehdi | P1 | — | S2-01 | 20 nov. après-midi | à faire |
| C-03 | Chargement du CSV fictif dans bronze puis silver | `src/masquage/`, `sql/` | Mehdi | P1 | — | C-02 | 21 nov. – 6 déc. | à faire |
| C-04 | Module de masquage : courriel, téléphone, IBAN, adresse, n° de contrat, mots-clés sensibles (santé, précarité) | `src/masquage/` | Mehdi | P1 | F2 | C-01 | 21 nov. – 6 déc. | à faire |
| C-05 | Pseudonymisation HMAC-SHA256 de l'identifiant client, clé hors du code (variable d'environnement) | `src/masquage/` | Mehdi | P1 | F2 | C-04 | 21 nov. – 6 déc. | à faire |
| C-06 | Rôles PostgreSQL, GRANT et vues filtrées conformes à la matrice d'accès | `sql/02_roles.sql` | Kevin | P1 | — | S2-03, C-02 | 21 nov. – 6 déc. | à faire |
| C-07 | Journal d'accès aux données (compte, action, table, lignes, IP, horodatage UTC) | `sql/03_audit.sql` | Kevin | P1 | — | C-02 | 21 nov. – 6 déc. | à faire |
| C-08 | FAQ et CGV fictives, indexation dans pgvector, recherche des passages | `data/`, `src/rag/` | Alex | P1 | F4 | C-01 | 21 nov. – 6 déc. | à faire |
| C-09 | Classement en 10 motifs et règles de transfert R1 à R4 | `src/classement/` | Kevin | P1 | F3, F5, R1–R4 | C-04 | 21 nov. – 6 déc. | à faire |
| C-10 | Client LLM derrière une interface unique (fournisseur interchangeable, sans rétention) | `src/llm/` | Alex | P1 | F4 | C-08 | avant le 7 déc. | à faire |
| C-11 | Filtre de sortie (R5) et consigne système anti-injection | `src/garde_fous/` | Kevin | P1 | R5 | C-10 | avant le 8 déc. | à faire |
| C-12 | Flux complet : message → masquage → classement → RAG → LLM → filtre → réponse ou transfert | `src/api/` | Alex | P1 | F1, F5 | C-04, C-09, C-10, C-11 | 8 déc. | à faire |
| C-13 | Script de purge (bronze > 30 j, puis durées de `docs/livrables/05-purge.md`) | `sql/04_purge.sql` | Mehdi | P1 | — | S2-05, C-02 | 8 déc. | à faire |
| C-14 | Tests : 0 donnée personnelle en clair sur le CSV et les cas pièges ; cohérence `statut` / `transfert_humain` | `tests/` | Mehdi | P1 | F2 | C-04 | 8 déc. | à faire |
| C-15 | Tests d'injection de prompt et de fuite (scénarios de `docs/livrables/08-risques.md`) | `tests/` | Kevin | P1 | R5 | C-11, S4-01 | 8 déc. | à faire |
| C-16 | Agrégats gold du tableau de bord : volume par canal et motif, taux de transfert, satisfaction | `sql/05_gold.sql` | Kevin | P2 | F8 | C-03 | 8 déc. | à faire |
| C-17 | Message d'information au client (IA, masquage) et note de satisfaction 1 à 5 | `src/api/` | Alex | P2 | F6, F7 | C-12 | si le temps le permet | à faire |
| C-18 | Recueil du choix de réutilisation (oui, non, non recueilli), stocké sans exploitation | `src/api/`, `sql/` | Mehdi | P2 | F9 | C-12 | si le temps le permet | à faire |
| C-19 | Démo de bout en bout et capture pour le rapport final | `docs/rapport/` | Alex | P2 | — | C-12 | 11 déc. | à faire |

### Vue par profil (code)

| Période | A : Alex | B : Mehdi | C : Kevin |
| --- | --- | --- | --- |
| **20 nov. après-midi** | Squelette du dépôt (C-01) | Schéma SQL (C-02) | — (matrice d'accès d'abord) |
| **21 nov. – 6 déc.** | Index RAG (C-08) ; client LLM (C-10) | Chargement CSV (C-03) ; masquage (C-04) ; HMAC (C-05) | Rôles et GRANT (C-06) ; journal d'accès (C-07) ; classement et règles (C-09) |
| **7 – 8 déc.** | Flux complet (C-12) | Purge (C-13) ; tests masquage (C-14) | Filtre de sortie (C-11) ; tests injection (C-15) ; agrégats gold (C-16) |
| **11 déc.** | Démo (C-19) | — (qualification RGPD) | — (lead SQL incident) |

---

## Vue par profil

| Séance | A : Alex | B : Mehdi | C : Kevin |
| --- | --- | --- | --- |
| **20 nov. matin** | Schéma du pipeline | Fiche projet | Comptes et rôles techniques ; ressource sécurité IA |
| **20 nov. après-midi** | Rôles de gouvernance | Inventaire et classification ; règle de purge | Matrice d'accès ; règle de revue des droits |
| **7 déc.** | Note de choix d'hébergement | Extrait du registre des traitements | Premières menaces ; requêtes SQL types |
| **8 déc.** | ADR-01 et ADR-02 ; mise à jour du CdC | Exigences | Analyse de risques allégée |
| **11 déc. matin** | Chronologie et périmètre de l'incident | Qualification RGPD ; plume de la note direction | Lead des requêtes SQL |
| **11 déc. après-midi** | Sections architecture du rapport | Sections données et légal ; intégration du PDF | Sections accès, risques, incident |
| **Pièces signées** | 01, 03, 07, 10, 11 | 00, 02, 05, 06, 09, note direction, rapport | 04, 08, 12, `sql/` |

## Chemin critique

L'inventaire de Mehdi (S2-01) bloque le plus de pièces : la matrice d'accès, la purge, le registre, la qualification RGPD et le rapport en dépendent. Il doit être prêt en premier l'après-midi du 20 novembre, avec les noms de tables du schéma d'Alex (S1-03).

Côté code, le module de masquage de Mehdi (C-04) bloque le classement, les tests et le flux complet : il doit tourner avant fin novembre. Le journal d'accès de Kevin (C-07) peut reprendre les colonnes de `silver_data_access_log` du TP Sorvenne (timestamp, user, action, object, rows, src), ce qui permet de s'entraîner aux requêtes SQL d'enquête avant le 11 décembre.
