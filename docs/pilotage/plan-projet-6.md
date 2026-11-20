---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : sujet validé par l'enseignant et rôles A/B/C attribués"
owner: <nom>
ia: "Plan d'action et répartition proposés par Claude (Claude Code) à partir de sujets.md ; à relire et valider par le groupe"
---

# Plan d'action : projet 6, assistant IA de service client

Groupe de 3 · Souveraineté et sécurité de la donnée · M2 Data Engineer · 2026-2027

## Sommaire

1. [Le contexte à fixer (fiche projet)](#1-le-contexte-à-fixer-fiche-projet)
2. [La répartition en 3 rôles](#2-la-répartition-en-3-rôles)
3. [Ce que chacun livre, jour par jour](#3-ce-que-chacun-livre-jour-par-jour)
4. [Organisation pratique](#4-organisation-pratique)
5. [À faire avant midi (20 novembre)](#5-à-faire-avant-midi-20-novembre)

---

## 1. Le contexte à fixer (fiche projet)

Organisation fictive proposée, à renommer si besoin :

**« Nérola Énergie »**, un fournisseur d'électricité grand public d'environ 400 000 clients. Son assistant IA répond sur le site et dans l'app (factures, déménagement, relevés de compteur, réclamations), et passe la main à un conseiller humain quand il le faut.

### Le pipeline (bronze → silver → gold)

| Étape | Contenu |
|---|---|
| **Sources** | Widget de chat (SaaS de ticketing type Zendesk ou Intercom), e-mails du support, CRM clients (contrat, adresse, IBAN partiel), base de connaissances (FAQ, CGV) |
| **Bronze** | Conversations brutes, transcriptions, métadonnées (horodatage, canal, IP, ID client) |
| **Silver** | Conversations nettoyées, données personnelles détectées puis masquées ou pseudonymisées (HMAC), rattachement au client, étiquetage (motif, satisfaction) |
| **Gold** | 1) Index RAG de la base de connaissances. 2) Jeu d'entraînement pour le fine-tuning, sans données personnelles. 3) Tableau de bord qualité du support. 4) Export d'analyse pour le marketing |
| **Exposition** | Le chatbot (appel à un LLM par API), le dashboard du support, l'export vers le marketing |
| **Cloud / SaaS** | Le SaaS de ticketing, le fournisseur du LLM (option US par API, option UE, ou modèle auto-hébergé), un entrepôt cloud |
| **Métiers** | Service client, marketing, juridique/DPO, RSSI, équipe data/ML |

### Les enjeux propres au sujet, à faire ressortir dans chaque livrable

- **Les clients confient des choses spontanément** : IBAN, santé (« je suis sous assistance respiratoire »), situation de précarité.
- **Ce que le modèle retient** : la mémorisation lors du fine-tuning, et la rétention des prompts chez le fournisseur.
- **L'hébergement** : Cloud Act, transferts hors UE, réutilisation des données par le fournisseur.
- **Les risques IA** : injection de prompt, fuite des données d'un client vers un autre via le RAG, hallucination.
- **La base légale** : l'exécution du contrat pour répondre au client, mais l'intérêt légitime ou le consentement pour **réutiliser** les conversations à l'entraînement. C'est le cœur du sujet.

---

## 2. La répartition en 3 rôles

Chacun **possède** un axe (il est `owner` et signe ses pièces), mais tout le monde relit tout.

| | **A : Architecture et hébergement** | **B : Données et conformité** | **C : Accès, risques et incident** |
|---|---|---|---|
| **Responsabilité** | Schéma du pipeline, choix du cloud et du LLM, sécurité du pipeline IA | Ce que contiennent les données, ce que la loi permet, combien de temps on les garde | Qui accède à quoi, ce qui peut mal tourner, l'enquête |
| **Profil idéal** | À l'aise avec l'archi et le cloud | Rigoureux, à l'aise avec le RGPD | À l'aise avec le SQL et l'analyse |
| **Nom** | _à compléter_ | _à compléter_ | _à compléter_ |

---

## 3. Ce que chacun livre, jour par jour

| Date | A | B | C |
|---|---|---|---|
| **20 nov. matin** | **Schéma du pipeline** (diagram as code, Mermaid par exemple) | **Fiche projet** (contexte, métiers, outils) | Liste des comptes et des rôles techniques, relecture de la fiche |
| **20 nov. après-midi** | **Rôles de gouvernance** (propriétaire des données, DPO, RSSI, responsable ML) | **Inventaire et classification** (table par table, colonne par colonne : personnelle, sensible, catégorie particulière, niveau de classification) + **règle de purge** (bronze 30 j, conversations…, jeu d'entraînement…) | **Matrice d'accès** + **règle de revue des droits** (qui vérifie, à quelle fréquence) |
| **7 déc.** | **Note de choix d'hébergement** : LLM US par API, LLM UE (SecNumCloud ou non) ou auto-hébergé, avec un tableau comparatif et les options écartées | **Extrait du registre des traitements** : au moins 2 traitements (« répondre au client » et « améliorer le modèle »), avec base légale, durée et destinataires | Préparation : premières menaces, requêtes SQL types pour l'incident |
| **8 déc.** | **2 fiches de décision d'architecture (ADR)** : 1) où tourne le LLM ; 2) masquage des données personnelles *avant* l'entraînement plutôt qu'après (ou pas d'entraînement sur les conversations) | **Exigences** (dérivées des risques : masquage, durée de rétention, opt-out, clause de non-réutilisation chez le fournisseur) | **Analyse de risques allégée** (scénarios IA : injection de prompt, mémorisation, fuite via le RAG, accès d'un prestataire, export marketing) |
| **11 déc. matin** | Chronologie et périmètre technique de l'incident | Qualification RGPD : est-ce une violation ? Faut-il notifier la CNIL sous 72 h ? Faut-il informer les personnes ? | **Lead des requêtes SQL** (qui, quoi, quand, d'où, attention à l'heure UTC) |
| **Rapport final** | Parties architecture et hébergement | Parties données, légal, conservation | Parties accès, risques, incident |

- **Note pour la direction (11 déc.)** : rédigée à trois, B tient la plume.
- **Rapport final PDF** : un intégrateur (par exemple B) harmonise le ton. Chacun rédige les sections tirées de ses pièces.
- **11 déc. après-midi** : examen écrit individuel. Chacun doit pouvoir justifier **tous** les choix, pas seulement les siens.

---

## 4. Organisation pratique

### Arborescence du dépôt

```
projet-6/
├── 00-fiche-projet.md
├── 01-schema-pipeline.md      (+ schema-pipeline.mmd)
├── 02-inventaire.md
├── 03-roles.md
├── 04-matrice-acces.md
├── 05-purge.md
├── 06-registre.md
├── 07-hebergement.md
├── 08-risques.md
├── 09-exigences.md
├── 10-adr-01.md
├── 11-adr-02.md
├── 12-incident.md
├── sql/
│   └── *.sql
└── rapport/
```

### Règles de travail

- **Un en-tête YAML sur chaque fichier**, avec `owner` et une ligne `ia` honnête (par exemple « structure proposée par Claude, choix et rédaction validés par X »).
- **Une liste des options écartées dans chaque fiche** : le sujet insiste dessus et c'est noté.
- **10 minutes de synchro** en début et fin de séance pour vérifier la cohérence : les noms de tables et de colonnes de l'inventaire (B) doivent être les mêmes dans la matrice (C) et dans le schéma (A).
- **Aucune donnée réelle** : quelques lignes de conversation fictives suffisent pour illustrer.
- **La ressource sur la sécurité des pipelines d'IA** annoncée par l'enseignant sera la base de l'analyse de risques (C) et des ADR (A). La demander dès aujourd'hui.
- Chacun signe au moins une pièce. Avec cette répartition, chacun en signe plusieurs.

---

## 5. À faire avant midi (20 novembre)

- [ ] Attribuer les rôles A, B et C
- [ ] Valider le contexte avec l'enseignant (nom, secteur, les 4 sorties gold)
- [ ] Livrer la fiche projet (B)
- [ ] Livrer le schéma du pipeline (A)
- [ ] Demander la ressource sur la sécurité des pipelines d'IA
