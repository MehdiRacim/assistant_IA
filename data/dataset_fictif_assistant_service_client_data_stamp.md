---
audience: equipe
maturity: brouillon
maturity_note: "À revalider après validation du schéma et de la classification par le groupe"
owner: à attribuer
ia: "Document généré avec Copilot à partir du dataset fictif ; le groupe doit valider les classifications et les choix de gouvernance"
---

# Data stamp — conversations de l’assistant de service client

## 1. Identification du jeu de données

| Propriété | Description |
|---|---|
| Nom | Conversations fictives de l’assistant de service client |
| Fichier associé | `dataset_fictif_assistant_service_client.csv` |
| Organisation | Nérola Énergie, fournisseur d’électricité fictif |
| Description | Exemples de demandes clients, réponses de l’assistant et métadonnées de traitement |
| Format | CSV UTF-8, séparateur virgule, première ligne contenant les noms de colonnes |
| Granularité | Une ligne par conversation |
| Volume | 100 lignes de données, 13 colonnes |
| Période simulée | Du 1er au 21 octobre 2026 (horodatages UTC) |
| Origine | Données créées artificiellement pour illustrer le projet ; aucune collecte réelle |
| Usages envisagés | Illustration de l’inventaire et de la classification ; exemples de tableaux de bord qualité |
| Usages exclus en l’état | Entraînement ou évaluation réelle d’un modèle, prise de décision sur des clients, mesure représentative de la qualité du service |

## 2. Dictionnaire des colonnes

Les types ci-dessous sont les types logiques à utiliser lors d’un chargement dans une base analytique. Le CSV lui-même ne stocke pas de types.

| Colonne | Type logique | Null | Description et domaine | Exemple | Classification indicative |
|---|---|---:|---|---|---|
| `conversation_id` | Chaîne (`STRING`) | Non | Identifiant synthétique unique de conversation, au format `CONV-` suivi de quatre chiffres. | `CONV-0001` | Interne ; identifiant pseudonyme dans un contexte réel |
| `horodatage_utc` | Horodatage (`TIMESTAMP`) | Non | Date et heure simulées de la conversation, au format ISO 8601 UTC (`Z`). | `2026-10-01T07:00:00Z` | Donnée personnelle indirecte si rattachée à une personne |
| `canal` | Chaîne catégorielle (`STRING`) | Non | Canal simulé : `site_web`, `application` ou `courriel`. | `site_web` | Interne |
| `motif` | Chaîne catégorielle (`STRING`) | Non | Motif principal : `facture`, `paiement`, `demenagement`, `releve_compteur`, `reclamation`, `contrat`, `espace_client`, `souscription`, `resiliation` ou `consommation`. | `facture` | Donnée personnelle indirecte si rattachée à une personne |
| `message_client` | Texte (`STRING` / `TEXT`) | Non | Message fictif du client. Les éventuelles informations identifiantes ou sensibles sont représentées par des marqueurs tels que `[EMAIL_MASQUE]` ou `[DONNEE_SENSIBLE_MASQUEE]`. | `Je ne comprends pas le montant de ma dernière facture.` | Potentiellement personnelle ; peut être sensible selon le contenu |
| `reponse_assistant` | Texte (`STRING` / `TEXT`) | Non | Réponse fictive de l’assistant, parfois orientée vers un transfert à un conseiller. | `Vous pouvez consulter le détail ...` | Interne ; peut devenir personnelle si contextualisée par la conversation |
| `statut` | Chaîne catégorielle (`STRING`) | Non | Issue simulée : `resolu_assistant` ou `transfere_conseiller`. | `resolu_assistant` | Donnée personnelle indirecte si rattachée à une personne |
| `transfert_humain` | Entier (`INT`) | Non | Indicateur de transfert : `1` si un conseiller est sollicité, `0` sinon. Cohérent avec `statut`. | `0` | Donnée personnelle indirecte si rattachée à une personne |
| `satisfaction_1_5` | Entier (`INT`) | Non | Note fictive de satisfaction, comprise entre 1 et 5. | `4` | Donnée personnelle indirecte si rattachée à une personne |
| `donnee_personnelle_detectee` | Chaîne catégorielle (`STRING`) | Non | Indique si le message contient un marqueur simulant une donnée personnelle : `oui` ou `non`. | `oui` | Métadonnée de confidentialité ; potentiellement personnelle |
| `donnee_personnelle_masquee` | Chaîne catégorielle (`STRING`) | Non | Indique si un marqueur de donnée personnelle ou sensible est présent à la place de l’information : `oui` ou `non`. | `oui` | Métadonnée de confidentialité ; potentiellement personnelle |
| `donnee_sensible_detectee` | Chaîne catégorielle (`STRING`) | Non | Indique si le message contient le marqueur fictif `[DONNEE_SENSIBLE_MASQUEE]` : `oui` ou `non`. | `non` | Métadonnée relative à une donnée potentiellement sensible |
| `consentement_entrainement` | Chaîne catégorielle (`STRING`) | Non | Valeur illustrative : `oui`, `non` ou `non_recueilli`. Ce champ ne constitue pas une preuve de consentement. | `non_recueilli` | Donnée relative à une préférence ; personnelle si associée à un client |

## 3. Profil et contrôles observés

- 100 conversations, avec 10 lignes pour chacun des 10 motifs.
- Canaux : 34 `site_web`, 33 `application`, 33 `courriel`.
- Statuts : 83 `resolu_assistant`, 17 `transfere_conseiller`.
- 10 lignes signalent une donnée personnelle masquée ; 2 signalent un marqueur de donnée sensible.
- Aucun champ vide dans les 100 lignes.
- `transfert_humain` vaut `1` pour les conversations au statut `transfere_conseiller`, et `0` pour les autres.
- Les données sont générées et répétitives ; les distributions et notes ne reflètent ni des clients ni une activité réelle.

## 4. Classification et précautions

Les messages libres sont à considérer comme potentiellement personnels par défaut dans un pipeline réel : les clients peuvent y saisir spontanément des coordonnées, des informations financières ou des informations sensibles. Dans ce fichier d’exemple, ces éléments sont remplacés par des marqueurs entre crochets ; aucun nom, adresse, IBAN, courriel ou identifiant réel n’est présent.

Les colonnes `conversation_id`, `horodatage_utc`, `motif`, `statut`, `satisfaction_1_5` et les indicateurs de confidentialité ne permettent pas, à eux seuls, d’identifier une personne dans cet échantillon. Dans un système réel, leur association à des conversations, comptes ou données CRM pourrait néanmoins les rendre personnelles ou indirectement identifiantes.

Les indicateurs `donnee_personnelle_detectee`, `donnee_personnelle_masquee` et `donnee_sensible_detectee` décrivent les marqueurs présents dans cet exemple. Ils ne démontrent pas l’efficacité d’un détecteur, d’une pseudonymisation ou d’un masquage automatisé.

## 5. Options écartées

- Utiliser des conversations, coordonnées ou identifiants de clients réels.
- Ajouter des données CRM ou un identifiant permettant de relier les lignes à une personne.
- Présenter les valeurs de consentement fictives comme une preuve de base légale ou comme une autorisation d’entraînement.
- Utiliser ce jeu répétitif pour entraîner, évaluer ou mettre en production un modèle.
