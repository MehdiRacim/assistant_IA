---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : journaux de l'incident reçus (11 décembre), requêtes testées sur ces journaux, et noms des titulaires des fonctions fixés par Nérola"
owner: Kevin
ia: "Procédure d'urgence rédigée avec l'aide de Claude (Claude Code) à partir du cours (séance 1, TP), de 03-roles, 04-matrice-acces, 05-purge, 07-hebergement, 08-risques et 09-exigences ; à relire et valider par Kevin"
cadre_legal:
  - "RGPD art. 33 : notifier la CNIL au plus tard 72 h après avoir pris connaissance d'une violation, sauf risque improbable pour les personnes ; documenter toute violation, même non notifiée"
  - "RGPD art. 34 : informer les personnes concernées quand le risque est élevé"
  - "RGPD art. 28 et 33.2 : le sous-traitant prévient Nérola de toute violation (sous 24 h selon EX-26)"
---

# Incident : procédure d'urgence et enquête

Ce document dit **quoi faire, qui prévenir et dans quel ordre** quand un incident touche le pipeline. Il répond à l'exigence EX-25 ([09-exigences](09-exigences.md)) et sert de base à l'enquête du 11 décembre (section 6).

Il suit l'ordre du cours (séance 1) : on **détecte**, on **répond**, puis on **rétablit**.

## 1. Les règles d'or

> **En bref** : prévenir le RSSI tout de suite, noter l'heure, ne rien effacer, couper l'accès suspect, prévenir le DPO.

1. **Prévenir le RSSI immédiatement.** Il pilote la gestion des incidents ([03-roles](03-roles.md)).
2. **Noter l'heure de découverte**, en UTC et à Paris : le délai de 72 h vers la CNIL part de ce moment.
3. **Ne rien effacer.** Le journal est la preuve : les lignes liées à un incident ouvert sont gelées jusqu'à sa clôture ([05-purge](05-purge.md)).
4. **Couper l'accès suspect** avant de chercher à tout comprendre.
5. **Prévenir le DPO** dès qu'une donnée personnelle a pu être touchée : c'est lui qui qualifie la violation.

## 2. Qui prévenir

> **En bref** : le RSSI pilote, le DPO qualifie, la direction décide de la notification, l'équipe data exécute. Ce sont des fonctions, pas des personnes nommées.

| Qui | Son rôle dans l'incident | Source |
| --- | --- | --- |
| **RSSI** | Pilote la réponse technique : décide de couper un accès, lance l'enquête | 03-roles (rôles et RACI : R) |
| **DPO** | Qualifie : violation de données personnelles ou non, risque pour les personnes | 03-roles (RACI : R), EX-25 |
| **Direction** | Décide de notifier la CNIL et d'informer les clients ; en répond | 03-roles (RACI : A) |
| **Équipe data** | Applique les coupures et les corrections (`REVOKE`, secrets, restauration) ; aide à l'enquête | 03-roles (RACI : C) |
| **Propriétaire de la table touchée** | Est informé ; confirme quels droits rétablir | 03-roles (RACI : I) |
| **Responsable ML** | Est informé si le modèle ou le jeu d'entraînement est concerné | 03-roles (RACI : I) |
| **Sous-traitant concerné** (ticketing, hébergeur) | Prévient Nérola sous 24 h s'il découvre une violation ; aide à l'enquête | EX-26 |

## 3. La procédure, étape par étape

> **En bref** : quatre temps. La première heure pour contenir, quelques heures pour enquêter, moins de 72 h pour qualifier et notifier, puis le retour à la normale.

### 3.1 Première heure : détecter et contenir (RSSI, équipe data)

> **En bref** : on confirme l'alerte, on protège les preuves et on coupe l'accès suspect.

| # | Action | Qui | Comment, dans notre dépôt |
| --- | --- | --- | --- |
| 1 | Confirmer l'alerte : quel compte, quelle action, quelle table | RSSI | Requêtes 1 à 7 de [`requetes_incident.sql`](../../sql/enquete/requetes_incident.sql) |
| 2 | Ouvrir la fiche d'incident : heure de découverte (UTC et Paris), qui a donné l'alerte | RSSI | Section 6 de ce document |
| 3 | Geler les preuves : suspendre la purge des lignes du journal concernées | RSSI, équipe data | `svc_purge` ne supprime pas les lignes liées à un incident ouvert (05-purge, 04-matrice-acces § 4.2) |
| 4 | Couper l'accès suspect : retirer les droits du compte (`REVOKE`), mettre fin à ses accès temporaires | Équipe data, sur décision du RSSI | Droits de la [matrice](04-matrice-acces.md) |
| 5 | Si c'est un compte de service : remplacer son secret | Équipe data | Secret Manager ([07-hebergement](07-hebergement.md)) ; secrets changés « aussitôt après un incident » (04-matrice-acces § 6) |
| 6 | Prévenir le DPO si une donnée personnelle a pu être touchée | RSSI | — |

### 3.2 Les heures suivantes : enquêter (lead SQL : Kevin)

> **En bref** : on reconstitue qui a fait quoi, quand, d'où, depuis quand, et quelles données sont touchées.

| Question | Requête | Point d'attention |
| --- | --- | --- |
| Que s'est-il passé ? | 1 à 7 | Comparer à ce que la matrice autorise |
| Qui, quoi, quand, d'où ? | 8 | Le journal est en UTC : donner aussi l'heure de Paris |
| Depuis quand ? | 9 | Le premier accès anormal, pas seulement le dernier |
| Quelles données sont touchées ? | 10 | Niveau C0 à C3 de l'[inventaire](02-inventaire.md) ; une table C3 peut contenir de la santé (art. 9) |

Pour lire le contenu des conversations pendant l'enquête, le RSSI passe par un accès temporaire (T), validé et journalisé (04-matrice-acces).

### 3.3 Avant 72 h : qualifier et notifier (DPO, direction)

> **En bref** : le DPO dit s'il y a violation et quel est le risque ; la direction décide de prévenir la CNIL et les clients.

1. **Le DPO qualifie** à partir des résultats de la requête 10 : des données personnelles ont-elles été lues, copiées, modifiées ou supprimées sans droit ? Quel est le risque pour les clients ?
2. **La direction décide** :
   - **Notifier la CNIL** au plus tard 72 h après la découverte, sauf si la violation n'est pas susceptible d'engendrer un risque pour les personnes (art. 33).
   - **Informer les clients concernés** si le risque est élevé (art. 34). Pour une table C3, la santé est possible (art. 9).
3. **Documenter la violation** dans tous les cas, même sans notification (art. 33) : faits, effets, mesures prises.

### 3.4 Rétablir et tirer les leçons (RSSI, équipe data, propriétaires)

> **En bref** : on revient à un état sain, on corrige la cause, et on met à jour les documents.

| Action | Qui | Source |
| --- | --- | --- |
| Si des données ont été modifiées ou supprimées : repartir d'une sauvegarde saine (instantanés de 35 jours) | Équipe data ; le DBA passe par `fn_break_glass` | Cours (séance 1), 07-hebergement, 04-matrice-acces § 5.1 |
| Corriger le droit trop large qui a permis l'incident, puis faire une revue des droits complète | RSSI, propriétaires | 04-matrice-acces § 6 |
| Clore l'incident : les lignes gelées du journal reprennent leur durée normale | RSSI | 05-purge |
| Mettre à jour l'analyse de risques et les exigences | Kevin, Mehdi | [08-risques](08-risques.md), 09-exigences |

## 4. Situations types

> **En bref** : la première action à faire selon le signal reçu, reliée aux scénarios de 08-risques.

| Signal | Scénario | Première action |
| --- | --- | --- |
| Lecture massive ou hors horaires par une personne | M8 | Retirer les droits du compte, puis requêtes 8 à 10 |
| Un compte de service touche une table hors de sa matrice | M8, M2 | Remplacer son secret, retirer le droit en trop, requête 3 |
| Accès depuis une adresse hors du réseau interne | M6, M8 | Couper l'accès du compte, vérifier l'origine (requête 7) |
| Un sous-traitant signale une violation | M6 | Prévenir le DPO aussitôt : le délai de 72 h court déjà |
| Donnée personnelle retrouvée en clair (masquage raté) | M1 | Prévenir le DPO ; corriger le masquage (EX-01) et vérifier les journaux (EX-10) |

## 5. Où trouver quoi dans le dépôt

| Besoin | Fichier |
| --- | --- |
| Requêtes d'enquête | [`sql/enquete/requetes_incident.sql`](../../sql/enquete/requetes_incident.sql) |
| Droits normaux de chaque rôle | [04-matrice-acces](04-matrice-acces.md) |
| Niveau de sensibilité des tables | [02-inventaire](02-inventaire.md) |
| Qui décide quoi (RACI) | [03-roles](03-roles.md) |
| Gel du journal, sauvegardes | [05-purge](05-purge.md) |
| Secrets, clés, sauvegardes sur GCP | [07-hebergement](07-hebergement.md) |
| Scénarios de risque | [08-risques](08-risques.md) |
| Exigences EX-25 et EX-26 | [09-exigences](09-exigences.md) |

## 6. Enquête du 11 décembre

> **En bref** : à remplir en séance avec les journaux reçus, chacun sur sa partie.

### 6.1 Fiche d'incident (RSSI)

| Rubrique | Valeur |
| --- | --- |
| Heure de découverte (UTC / Paris) | *à remplir* |
| Qui a donné l'alerte | *à remplir* |
| Compte(s) suspect(s) | *à remplir* |
| Accès coupé à (UTC / Paris) | *à remplir* |

### 6.2 Résultats des requêtes SQL (S5-01, Kevin)

*À remplir avec les résultats des requêtes 1 à 10.*

### 6.3 Chronologie et périmètre technique (S5-02, Alex)

*À remplir.*

### 6.4 Qualification RGPD (S5-03, Mehdi)

*À remplir : violation ou non, notification CNIL sous 72 h, information des personnes.*

### 6.5 Note pour la direction (S5-04, Mehdi, avec tous)

*À remplir : actions de la première heure et décisions attendues.*

## 7. Options écartées

- **Enquêter avant de couper l'accès** : pendant l'enquête, le compte peut continuer à lire ; on coupe d'abord.
- **Supprimer les lignes du journal une fois l'incident compris** : elles sont la preuve pour la CNIL ; elles restent gelées jusqu'à la clôture.
- **Laisser l'équipe data décider seule de la notification** : la notification relève de la direction, après qualification par le DPO (03-roles).
- **Attendre d'avoir toutes les réponses pour prévenir le DPO** : le délai de 72 h court depuis la découverte, pas depuis la fin de l'enquête.
