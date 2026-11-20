---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : noms de tables et de colonnes confirmés en synchro S2-06 avec le schéma (Alex) et la matrice d'accès (Kevin)"
owner: Mehdi
ia: "Inventaire et classification proposés par Claude (Claude Code) à la demande de Mehdi, à partir du schéma du pipeline, du data stamp et du cahier des charges v1 ; colonnes ajoutées et niveaux de classification à relire et valider par Mehdi"
---

# Inventaire et classification des données

Les 12 tables du [schéma du pipeline](01-schema-pipeline.md), colonne par colonne. Le texte libre des clients est la donnée la plus risquée du pipeline : même masqué, il est classé **Restreint**, car un masquage n'est jamais parfait et un client peut y avoir écrit une information de santé.

## 1. Échelle de classification

| Niveau | Nom | Définition | Exemples dans le pipeline |
| --- | --- | --- | --- |
| **C0** | Public | Publiable sans dommage | FAQ, CGV, index RAG |
| **C1** | Interne | Aucune donnée personnelle ; usage interne à Nérola | Agrégats du tableau de bord, horodatages d'ingestion |
| **C2** | Confidentiel | Données personnelles pseudonymisées ou indirectes ; accès sur besoin d'en connaître | Pseudonyme client, adresse IP, motif, note de satisfaction |
| **C3** | Restreint | Données directement identifiantes, financières, catégorie particulière (même possible), ou moyen de réidentifier | Texte libre des clients, CRM, clé HMAC |

Une table prend le niveau de sa colonne la plus haute.

**Colonnes de classification :**

- **Perso.** : `directe` (identifie la personne seule), `indirecte` (pseudonyme, ou attribut d'une ligne rattachable à une personne), `non`.
- **Sensible** : donnée personnelle à risque élevé sans relever de l'article 9 : financière, précarité, localisation, ou révélant qu'une donnée sensible a été confiée.
- **Art. 9** : catégorie particulière au sens de l'article 9 du RGPD (ici, la santé). `possible` signifie qu'elle peut subsister dans un texte libre si le masquage échoue.

Dans une table rattachée à un client (par `client_pseudo` ou `conversation_id`), toute colonne qui décrit cette personne est au moins une donnée personnelle indirecte : la pseudonymisation n'est pas une anonymisation.

## 2. Synthèse par table

| Couche | Table | v1 | Perso. | Art. 9 | Niveau | Conservation |
| --- | --- | --- | --- | --- | --- | --- |
| Bronze | `bronze_chat_messages` | Oui | indirecte | possible | **C3** | 30 j |
| Bronze | `bronze_support_emails` | Oui | indirecte | possible | **C3** | 30 j |
| Bronze | `bronze_crm_clients` | Non | directe | non | **C3** | Remplacée à chaque extraction, 30 j max |
| Bronze | `bronze_kb_documents` | Oui | non | non | C0 | En vigueur + 1 an |
| Silver | `silver_conversations` | Oui | indirecte | possible | **C3** | 6 mois |
| Silver | `silver_clients_pseudo` | Non | indirecte | non | **C3** | Durée du contrat |
| Silver | `silver_kb_chunks` | Oui | non | non | C0 | Durée de la version du document |
| Silver | `silver_data_access_log` | Oui | directe (salariés) | non | C2 | 1 an |
| Gold | `gold_rag_index` | Oui | non | non | C0 | Durée de la version du document |
| Gold | `gold_support_quality` | Oui | non (agrégats, seuil 5) | non | C1 | 3 ans |
| Gold | `gold_training_set` | Non | indirecte | possible | **C3** | 12 mois, retrait sur opposition |
| Gold | `gold_marketing_export` | Non | non (agrégats, seuil 10) | non | C1 | 2 ans |

Les durées sont justifiées dans la [règle de purge](05-purge.md).

## 3. Détail colonne par colonne

### Bronze

#### `bronze_chat_messages` : messages du widget, un message par ligne · C3

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `message_id` | TEXT | Identifiant unique du message | indirecte | non | non | C2 |
| `conversation_id` | TEXT | Conversation d'appartenance (`CONV-0001`) | indirecte | non | non | C2 |
| `horodatage_utc` | TIMESTAMPTZ | Date et heure du message (UTC) | indirecte | non | non | C2 |
| `canal` | TEXT | `site_web` ou `application` | indirecte | non | non | C2 |
| `client_pseudo` | TEXT | Identifiant client pseudonymisé (HMAC-SHA256) ; vide si client non connecté | indirecte | non | non | C2 |
| `ip_source` | INET | Adresse IP du client | indirecte | oui (localisation) | non | C2 |
| `emetteur` | TEXT | `client`, `assistant` ou `conseiller` | indirecte | non | non | C2 |
| `texte_masque` | TEXT | Texte du message après masquage (`[EMAIL_MASQUE]`, `[IBAN_MASQUE]`…) | indirecte | oui (résidu possible) | **possible** | **C3** |
| `marqueurs_detectes` | TEXT[] | Types de données masquées (`EMAIL`, `IBAN`, `SANTE`…) | indirecte | oui (révèle une confidence) | non | C2 |
| `ingestion_utc` | TIMESTAMPTZ | Date d'arrivée dans l'entrepôt | non | non | non | C1 |

#### `bronze_support_emails` : courriels reçus par le support · C3

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `email_id` | TEXT | Identifiant du courriel | indirecte | non | non | C2 |
| `conversation_id` | TEXT | Conversation d'appartenance | indirecte | non | non | C2 |
| `horodatage_utc` | TIMESTAMPTZ | Date de réception (UTC) | indirecte | non | non | C2 |
| `expediteur_pseudo` | TEXT | Adresse de l'expéditeur pseudonymisée (HMAC) ; l'adresse en clair n'est pas stockée | indirecte | non | non | C2 |
| `client_pseudo` | TEXT | Identifiant client pseudonymisé si le courriel est rattaché à un client | indirecte | non | non | C2 |
| `objet_masque` | TEXT | Objet du courriel après masquage | indirecte | oui (résidu possible) | **possible** | **C3** |
| `corps_masque` | TEXT | Corps du courriel après masquage | indirecte | oui (résidu possible) | **possible** | **C3** |
| `nb_pieces_jointes` | INT | Nombre de pièces jointes ; leur contenu n'est pas ingéré | indirecte | non | non | C2 |
| `marqueurs_detectes` | TEXT[] | Types de données masquées | indirecte | oui (révèle une confidence) | non | C2 |
| `ingestion_utc` | TIMESTAMPTZ | Date d'arrivée dans l'entrepôt | non | non | non | C1 |

#### `bronze_crm_clients` : extrait du CRM, après la v1 · C3

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `client_id_crm` | TEXT | Identifiant client du CRM, en clair | directe | non | non | **C3** |
| `contrat_id` | TEXT | Numéro de contrat | directe | non | non | **C3** |
| `adresse_postale` | TEXT | Adresse du point de livraison | directe | oui (domicile) | non | **C3** |
| `code_postal` | TEXT | Code postal | indirecte | non | non | C2 |
| `iban_partiel` | TEXT | 4 derniers caractères de l'IBAN | indirecte | oui (financière) | non | **C3** |
| `offre` | TEXT | Offre souscrite | indirecte | non | non | C2 |
| `date_debut_contrat` | DATE | Date de début du contrat | indirecte | non | non | C2 |
| `extraction_utc` | TIMESTAMPTZ | Date de l'extraction | non | non | non | C1 |

> **À discuter avec Alex (minimisation)** : aucune des quatre sorties gold n'utilise `adresse_postale` ni `iban_partiel`. Seul le rattachement `client_id_crm` → `client_pseudo` sert le pipeline. Proposition : retirer ces deux colonnes de l'extrait.

#### `bronze_kb_documents` : FAQ et CGV telles que publiées · C0

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `document_id` | TEXT | Identifiant du document | non | non | non | C0 |
| `type_document` | TEXT | `faq` ou `cgv` | non | non | non | C0 |
| `titre` | TEXT | Titre | non | non | non | C0 |
| `contenu` | TEXT | Texte publié | non | non | non | C0 |
| `version` | TEXT | Version du document | non | non | non | C0 |
| `date_publication` | DATE | Date d'entrée en vigueur | non | non | non | C0 |
| `date_retrait` | DATE | Date de remplacement ; vide si en vigueur | non | non | non | C0 |

### Silver

#### `silver_conversations` : une ligne par conversation, colonnes du data stamp · C3

Reprend les 13 colonnes du [data stamp](../../data/dataset_fictif_assistant_service_client_data_stamp.md), plus `client_pseudo` (ajout proposé, voir la note sous le tableau).

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `conversation_id` | TEXT | Identifiant de conversation (`CONV-0001`) | indirecte | non | non | C2 |
| `client_pseudo` | TEXT | Identifiant client pseudonymisé (HMAC) ; **ajout** | indirecte | non | non | C2 |
| `horodatage_utc` | TIMESTAMPTZ | Début de la conversation (UTC) | indirecte | non | non | C2 |
| `canal` | TEXT | `site_web`, `application` ou `courriel` | indirecte | non | non | C2 |
| `motif` | TEXT | L'un des 10 motifs | indirecte | oui pour `paiement` (difficulté de paiement possible) | non | C2 |
| `message_client` | TEXT | Message du client, masqué | indirecte | oui (résidu possible) | **possible** | **C3** |
| `reponse_assistant` | TEXT | Réponse de l'assistant | indirecte | non | non | C2 |
| `statut` | TEXT | `resolu_assistant` ou `transfere_conseiller` | indirecte | non | non | C2 |
| `transfert_humain` | INT | 1 si transfert, 0 sinon ; cohérent avec `statut` | indirecte | non | non | C2 |
| `satisfaction_1_5` | INT | Note de 1 à 5 | indirecte | non | non | C2 |
| `donnee_personnelle_detectee` | TEXT | `oui` / `non` | indirecte | non | non | C2 |
| `donnee_personnelle_masquee` | TEXT | `oui` / `non` | indirecte | non | non | C2 |
| `donnee_sensible_detectee` | TEXT | `oui` / `non` : le client a confié une donnée sensible | indirecte | oui (révèle une confidence) | non | C2 |
| `consentement_entrainement` | TEXT | `oui`, `non` ou `non_recueilli` ; préférence, pas une preuve de consentement | indirecte | non | non | C2 |

> **Pourquoi ajouter `client_pseudo`** : sans lui, impossible de retrouver les conversations d'un client qui demande l'effacement ou s'oppose à la réutilisation (droits des personnes, articles 17 et 21 du RGPD). Le jeu fictif ne le contient pas ; la colonne est vide en démonstration.

#### `silver_clients_pseudo` : correspondance pseudonyme ↔ contrat, après la v1 · C3

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `client_pseudo` | TEXT | Pseudonyme HMAC | indirecte | non | non | C2 |
| `contrat_id` | TEXT | Numéro de contrat en clair | directe | non | non | **C3** |
| `cle_version` | INT | Version de la clé HMAC utilisée (rotation) | non | non | non | C1 |
| `date_creation` | TIMESTAMPTZ | Création du rattachement | indirecte | non | non | C2 |

Cette table est le moyen de réidentifier : elle est classée C3 comme la clé HMAC.

#### `silver_kb_chunks` : FAQ et CGV découpées en passages · C0

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `chunk_id` | TEXT | Identifiant du passage | non | non | non | C0 |
| `document_id` | TEXT | Document source | non | non | non | C0 |
| `version` | TEXT | Version du document source | non | non | non | C0 |
| `position` | INT | Rang du passage dans le document | non | non | non | C0 |
| `texte` | TEXT | Texte du passage | non | non | non | C0 |

#### `silver_data_access_log` : journal d'accès aux données · C2

Colonnes reprises du journal du TP Sorvenne, pour rester compatibles avec les journaux fournis le 11 décembre. Kevin en reste propriétaire (matrice d'accès, enquête).

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `timestamp` | TIMESTAMPTZ | Date et heure de l'accès (UTC) | indirecte | non | non | C2 |
| `user` | TEXT | Compte nominatif du salarié ou compte de service | **directe** (salariés) | non | non | C2 |
| `action` | TEXT | `SELECT`, `INSERT`, `UPDATE`, `DELETE`, `COPY`… | indirecte | non | non | C2 |
| `object` | TEXT | Table ou vue concernée | non | non | non | C1 |
| `rows` | INT | Nombre de lignes lues ou modifiées | indirecte | non | non | C2 |
| `src` | INET | Adresse IP d'origine | indirecte | oui (localisation) | non | C2 |

Il contient des données personnelles des salariés : ils doivent être informés de la journalisation, et le journal ne sert qu'à la sécurité, pas à évaluer leur travail.

### Gold

#### `gold_rag_index` : vecteurs des passages FAQ et CGV · C0

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `chunk_id` | TEXT | Passage indexé | non | non | non | C0 |
| `document_id` | TEXT | Document source | non | non | non | C0 |
| `version` | TEXT | Version du document | non | non | non | C0 |
| `texte` | TEXT | Texte du passage | non | non | non | C0 |
| `embedding` | VECTOR | Vecteur (pgvector) | non | non | non | C0 |

Aucune conversation n'est indexée : c'est ce qui empêche qu'un client reçoive des éléments de la conversation d'un autre.

#### `gold_support_quality` : agrégats du tableau de bord · C1

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `semaine` | TEXT | Semaine ISO (`2026-W41`) | non | non | non | C1 |
| `canal` | TEXT | Canal | non | non | non | C1 |
| `motif` | TEXT | Motif | non | non | non | C1 |
| `nb_conversations` | INT | Nombre de conversations | non | non | non | C1 |
| `nb_transferts` | INT | Nombre de transferts à un conseiller | non | non | non | C1 |
| `taux_transfert` | NUMERIC | `nb_transferts / nb_conversations` | non | non | non | C1 |
| `satisfaction_moyenne` | NUMERIC | Moyenne de `satisfaction_1_5` | non | non | non | C1 |

Règle de seuil : une cellule de moins de 5 conversations n'est pas publiée (regroupée en « autres »). Sans seuil, une cellule d'une seule conversation renvoie à une personne.

#### `gold_training_set` : jeu d'entraînement, après la v1 · C3

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `exemple_id` | TEXT | Identifiant de l'exemple | indirecte | non | non | C2 |
| `conversation_id` | TEXT | Conversation source ; gardée pour pouvoir retirer l'exemple sur opposition | indirecte | non | non | C2 |
| `motif` | TEXT | Motif | indirecte | non | non | C2 |
| `question_masquee` | TEXT | Message du client, masqué | indirecte | oui (résidu possible) | **possible** | **C3** |
| `reponse_validee` | TEXT | Réponse relue par un conseiller | indirecte | non | non | C2 |
| `consentement_entrainement` | TEXT | Valeur au moment de l'extraction | indirecte | non | non | C2 |
| `date_extraction` | TIMESTAMPTZ | Date d'entrée dans le jeu | non | non | non | C1 |

Les conversations avec `donnee_sensible_detectee = 'oui'` n'entrent jamais dans ce jeu. Le choix entre `oui` seul et « tout sauf `non` » relève du registre (S3-02) et de l'ADR-02.

#### `gold_marketing_export` : export agrégé pour le marketing, après la v1 · C1

| Colonne | Type | Description | Perso. | Sensible | Art. 9 | Niveau |
| --- | --- | --- | --- | --- | --- | --- |
| `mois` | TEXT | Mois (`2026-10`) | non | non | non | C1 |
| `canal` | TEXT | Canal | non | non | non | C1 |
| `motif` | TEXT | Motif | non | non | non | C1 |
| `nb_conversations` | INT | Nombre de conversations | non | non | non | C1 |
| `satisfaction_moyenne` | NUMERIC | Note moyenne | non | non | non | C1 |

Règle de seuil : pas de cellule de moins de 10 conversations. Aucun texte, aucun pseudonyme ne sort vers le marketing.

## 4. Données hors de l'entrepôt

Le pipeline traite aussi des données en dehors des 12 tables : elles entrent dans le périmètre de la politique.

| Où | Ce qui s'y trouve | Niveau | Remarque |
| --- | --- | --- | --- |
| SaaS de ticketing | Conversations et courriels **avant masquage**, pièces jointes, adresse courriel en clair | **C3**, art. 9 possible | Durée de conservation et localisation à fixer par contrat (voir la purge) |
| KMS du cloud UE | Clé HMAC de pseudonymisation | **C3** | Jamais dans le code, l'entrepôt ou les journaux |
| Fournisseur du LLM | Prompts masqués et réponses | C3 | Non-rétention et non-réutilisation exigées (ADR-01) |
| Journaux applicatifs de l'API | Erreurs, temps de réponse | C1 | Ne doivent contenir aucun texte de message |
| Sauvegardes de l'entrepôt | Copie de toutes les tables | Niveau de la table la plus haute : **C3** | La purge s'y propage par expiration |

## 5. Exemples fictifs

Lignes tirées du jeu fictif (`data/dataset_fictif_assistant_service_client.csv`), telles qu'elles arrivent en `silver_conversations` :

| `conversation_id` | `canal` | `motif` | `message_client` | `statut` | `donnee_sensible_detectee` | `consentement_entrainement` |
| --- | --- | --- | --- | --- | --- | --- |
| CONV-0014 | application | paiement | J'ai saisi un nouvel IBAN [IBAN_MASQUE] et souhaite vérifier sa prise en compte. | resolu_assistant | non | non |
| CONV-0045 | courriel | reclamation | Une situation personnelle [DONNEE_SENSIBLE_MASQUEE] explique ma demande de délai. | transfere_conseiller | oui | non_recueilli |

**Écarts relevés dans le jeu fictif**, à transmettre à Kevin pour les tests des règles (C-09, C-14) : CONV-0014 vérifie un IBAN mais reste `resolu_assistant`, alors que la règle R3 impose un transfert ; même cas pour les demandes de copie de facture (CONV-0004, CONV-0009).

## 6. Options écartées

- **Classer le texte masqué en C2** : un masquage automatique laisse passer des cas (faute de frappe dans un IBAN, maladie citée sans mot-clé) ; le texte reste C3 tant qu'aucun test ne prouve le contraire.
- **Garder l'adresse courriel en clair dans `bronze_support_emails`** : elle ne sert à aucune sortie gold ; un pseudonyme suffit pour regrouper les courriels.
- **Ingérer les pièces jointes des courriels** : elles peuvent contenir une pièce d'identité, un RIB ou un certificat médical, et ne servent à aucune sortie.
- **Garder l'adresse IP en silver** : elle ne sert qu'à la sécurité de l'ingestion ; elle reste en bronze et disparaît à 30 jours.
- **Considérer `gold_training_set` comme anonyme** : `conversation_id` permet de remonter au client ; c'est une donnée pseudonymisée, donc personnelle.
- **Une échelle à 3 niveaux** (public, interne, confidentiel) : elle ne distingue pas le texte libre et la clé HMAC du simple pseudonyme, alors que leurs accès doivent différer.
