---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : sujet validé par l'enseignant (S1-01) et fiche recopiée dans le modèle fourni en séance"
owner: Mehdi
ia: "Fiche rédigée par Claude (Claude Code) à la demande de Mehdi, à partir de sujets.md, plan-projet-6.md, du cahier des charges v1, du schéma du pipeline et du data stamp ; contexte, choix et options écartées à relire et valider par Mehdi"
---

# Fiche projet : assistant IA de service client de Nérola Énergie

Projet 6 · Souveraineté et sécurité de la donnée · M2 Data Engineer 2026-2027 · 20 novembre 2026

Nérola Énergie veut un assistant IA qui répond aux questions courantes de ses clients sans jamais confier leurs données personnelles au modèle. La politique de sécurité du dossier porte sur le pipeline qui collecte les conversations, les masque, les stocke et les réutilise.

## 1. L'organisation

| Rubrique | Contenu |
| --- | --- |
| Nom | Nérola Énergie (organisation fictive) |
| Secteur | Fourniture d'électricité aux particuliers, en France métropolitaine |
| Taille | Environ 400 000 clients, environ 120 conseillers au service client |
| Canaux de contact | Site web, application mobile, courriel ; téléphone hors périmètre |
| Volume visé | De l'ordre de 3 000 conversations par jour avec l'assistant |
| Demandes types | Facture, paiement, déménagement, relevé de compteur, réclamation, contrat, espace client, souscription, résiliation, consommation (10 motifs du jeu d'exemple) |

## 2. Le projet

L'assistant répond sur le site et dans l'application à partir de la FAQ et des CGV (RAG), et transfère à un conseiller humain quand la demande l'exige : réclamation, résiliation, donnée sensible confiée, action sur le compte. Les conversations sont stockées masquées pour piloter la qualité du support. Leur réutilisation pour améliorer le modèle (fine-tuning) et un export pour le marketing sont envisagés après la v1 : le dossier les analyse, car c'est là que se jouent la base légale et la mémorisation.

| Dans la v1 | Après la v1 (analysé dans le dossier) |
| --- | --- |
| Réponse par RAG sur la FAQ et les CGV | Fine-tuning sur les conversations |
| Masquage des données personnelles à l'ingestion | Rattachement au CRM |
| Transfert vers un conseiller | Export d'analyse pour le marketing |
| Tableau de bord qualité du support | Actions sur le compte client |

## 3. Le pipeline en bref

Le détail est dans le [schéma du pipeline](01-schema-pipeline.md) (Alex).

| Étape | Contenu |
| --- | --- |
| Sources | Widget de chat et courriels du support (SaaS de ticketing), CRM clients (après la v1), base de connaissances (FAQ, CGV) |
| Ingestion | Masquage des données personnelles (Presidio + expressions régulières), pseudonymisation de l'identifiant client (HMAC-SHA256) |
| Bronze | Messages et courriels masqués, métadonnées techniques ; 30 jours |
| Silver | Conversations nettoyées, étiquetées (motif, statut, satisfaction), pseudonymisées ; journal d'accès aux données |
| Gold | 1) Index RAG de la FAQ et des CGV. 2) Agrégats du tableau de bord qualité. 3) Jeu d'entraînement (après la v1). 4) Export marketing agrégé (après la v1) |
| Exposition | Chatbot (API d'orchestration + LLM), tableau de bord du support, fine-tuning, export marketing |

## 4. Les données personnelles en jeu

| Donnée | Où elle apparaît | Pourquoi elle compte |
| --- | --- | --- |
| Coordonnées (courriel, téléphone, adresse) | Texte libre des messages, CRM | Identifiantes ; confiées spontanément |
| Données bancaires (IBAN) | Texte libre, CRM (IBAN partiel) | Risque de fraude |
| Santé (assistance respiratoire, handicap) | Texte libre | Catégorie particulière (art. 9 RGPD) |
| Précarité (impayés, demande de délai, chèque énergie) | Texte libre, motif « paiement » | Sensible, risque de discrimination |
| Identifiant client, adresse IP, horodatage | Métadonnées | Indirectement identifiantes |
| Comptes des salariés | Journal d'accès | Données personnelles des salariés |
| Choix de réutilisation de la conversation | `consentement_entrainement` | Conditionne la réutilisation pour l'entraînement |

Le détail, table par table et colonne par colonne, est dans l'[inventaire](02-inventaire.md).

## 5. Services cloud et SaaS

| Service | Rôle | Point de vigilance |
| --- | --- | --- |
| SaaS de ticketing (type Zendesk ou Intercom) | Widget de chat, courriels, reprise par les conseillers | Reçoit le texte **avant** masquage ; localisation et durée de conservation à fixer par contrat |
| Fournisseur du LLM | Rédige la réponse | Rétention des prompts, réutilisation pour son propre entraînement, Cloud Act : tranché dans l'ADR-01 (8 décembre) |
| Cloud UE (PostgreSQL managé + pgvector) | Entrepôt bronze, silver, gold et index RAG | Chiffrement, clés dans le KMS, sauvegardes |
| Outil de tableau de bord (Metabase ou équivalent) | Indicateurs qualité | Ne lit que la couche gold |

## 6. Les métiers concernés

| Métier | Ce qu'il attend du pipeline |
| --- | --- |
| Service client (conseillers, responsable) | Moins de demandes simples, des transferts avec l'historique masqué, un suivi de la qualité |
| Marketing | Comprendre les motifs de contact et la satisfaction (agrégats uniquement) |
| Juridique et DPO | Base légale de chaque usage, durées de conservation, droits des personnes |
| RSSI | Accès au moindre privilège, journalisation, hébergement, gestion d'incident |
| Équipe data et ML | Exploiter le pipeline, l'index RAG, et à terme améliorer le modèle |

## 7. Les enjeux propres au sujet

- **Ce qu'on confie au modèle** : les clients écrivent spontanément un IBAN, une adresse, une information de santé. Le masquage doit avoir lieu avant tout stockage et tout appel au LLM.
- **Ce que le modèle retient** : un modèle entraîné sur des conversations peut en restituer des fragments (mémorisation) ; le fournisseur peut conserver les prompts.
- **Où il est hébergé** : un LLM américain par API expose au Cloud Act et à un transfert hors UE ; un LLM européen ou auto-hébergé coûte plus cher.
- **La base légale** : répondre au client relève de l'exécution du contrat ; réutiliser sa conversation pour entraîner un modèle est un autre traitement, qui demande sa propre base légale. C'est le cœur du sujet.

## 8. Recevabilité du sujet

| Critère du sujet | Réponse |
| --- | --- |
| Un pipeline de données (sources, transformations, stockage, exposition) | Oui : sources → masquage → bronze, silver, gold → chatbot, tableau de bord, export |
| Des données personnelles | Oui, dont des catégories particulières confiées spontanément |
| Au moins un service cloud ou SaaS | Oui : SaaS de ticketing, fournisseur du LLM, cloud UE |
| Au moins deux métiers en plus de l'équipe data | Oui : service client, marketing, juridique et DPO, RSSI |
| Une taille tenable | Oui : un seul flux (les conversations), quatre sorties gold, 12 tables |

## 9. L'équipe et les outils

| Rôle | Membre | Pièces signées |
| --- | --- | --- |
| A : architecture et hébergement | Alex | Schéma, rôles, hébergement, ADR-01, ADR-02 |
| B : données et conformité | Mehdi | Fiche projet, inventaire, purge, registre, exigences, note direction, rapport final |
| C : accès, risques et incident | Kevin | Matrice d'accès, analyse de risques, enquête sur l'incident, requêtes SQL |

| Outil | Usage dans le projet |
| --- | --- |
| Git et GitHub | Dépôt du dossier, historique des décisions, relecture croisée |
| Markdown + en-tête YAML | Une pièce par livrable (`docs/livrables/`) |
| Mermaid | Schéma du pipeline en code (`schema-pipeline.mmd`) |
| SQL (PostgreSQL) | Schéma des tables, rôles et droits, purge, requêtes d'enquête (`sql/`) |
| VS Code + Claude Code | Rédaction assistée, déclarée dans la ligne `ia` de chaque pièce |
| Python : FastAPI, Presidio, spaCy | Démonstration de la v1 (masquage, orchestration) |
| Données | Jeu fictif de 100 conversations et son data stamp (`data/`) ; aucune donnée réelle |

## 10. Options écartées

- **Secteur bancaire** : le secret bancaire et la réglementation financière auraient pris le pas sur les enjeux propres à l'IA.
- **Opérateur télécom** : proche, mais les données de trafic et de localisation ajoutent un régime spécifique hors du sujet.
- **Inclure le canal téléphone** (transcription vocale) : la voix est une donnée supplémentaire et la taille du pipeline ne serait plus tenable.
- **Fine-tuning dès la v1** : la base légale de la réutilisation n'est pas tranchée ; il reste analysé dans le dossier (ADR-02) mais n'est pas livré.
- **Brancher le chatbot directement sur le CRM** : l'assistant pourrait lire ou modifier des données de compte ; reporté après la v1.
