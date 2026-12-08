---
audience: equipe
maturity: brouillon
owner: Kevin
ia: "Matrice et règle de revue améliorées avec l'aide de Claude."
donnees_personnelles: "Non dans ce document : il décrit les accès à des tables qui en contiennent (niveaux C2 et C3, santé possible dans le texte libre) sans en reproduire aucune"
cadre_legal:
  - "RGPD art. 5.1.c : minimisation (moindre privilège)"
  - "RGPD art. 6 et 25 : pas de traitement sans base légale, protection des données par défaut (refus par défaut)"
  - "RGPD art. 28 et 38-39 : sous-traitant sous contrat, DPO qui conseille et contrôle sans décider (séparation des tâches)"
  - "RGPD art. 24, 25 et 32 : mesures appropriées aux risques (proportionnalité)"
  - "RGPD art. 12.3, 15 et 17 : droits d'accès et d'effacement, traités en un mois (accès temporaire du DPO)"
---

# Matrice d'accès et revue des droits

Qui lit, écrit ou supprime quoi dans le pipeline, et comment on vérifie que ces droits restent justes. Noms de tables et de colonnes : ceux de l'[inventaire](02-inventaire.md). Propriétaire de chaque table : [rôles de gouvernance](03-roles.md).

## 1. Principes

> **En bref** : Chaque accès suit les quatre règles du cours : donner le minimum, séparer celui qui décide de celui qui applique et de celui qui contrôle, tout fermer au départ, protéger selon la sensibilité de la donnée.

Les quatre règles de la grille du cours (séance 2), et leur traduction dans le RGPD (séance 3) :

- **Moindre privilège** (minimisation, art. 5.1.c) : chaque compte reçoit le droit minimal que sa tâche exige (une vue plutôt que la table, la lecture plutôt que l'écriture).
- **Séparation des tâches** (art. 28 et 38-39) : le propriétaire décide d'un accès, l'équipe data l'applique, le RSSI le vérifie (03-roles.md) ; celui qui administre la base ne lit pas son contenu ; celui qui contrôle le journal ne peut pas le modifier ; personne ne valide ses propres droits.
- **Refus par défaut** (art. 6 et 25) : un compte naît sans droit ; on ouvre table par table. `PUBLIC` n'a aucun droit (section 5.2).
- **Proportionnalité** (art. 24, 25 et 32) : l'accès suit le niveau de classification de l'inventaire. Une personne ne lit les tables **C3** que par une vue filtrée ou un accès temporaire (seule exception : `gold_training_set` pour ML, après décision de l'ADR-02). Les tables C0 et C1 se lisent directement, par les seuls rôles qui en ont l'usage.

Règles d'application :

- Chaque personne a son propre compte, à son nom. Chaque compte de service a une seule fonction, aucune connexion interactive et un responsable désigné (section 3).
- Tout accès à des données personnelles est enregistré dans `silver_data_access_log`. PostgreSQL ne trace pas les lectures par défaut : la capture passe par une extension d'audit (par exemple pgAudit) ou par les journaux de la plateforme managée, à fixer dans C-07 ; `svc_audit` reporte ces traces dans le journal.
- Les fonctions sensibles (purge, journal) ne sont exécutées que par leur compte de service.

## 2. Codes utilisés

> **En bref** : Les lettres utilisées dans les tableaux : lire, écrire, insérer, supprimer, exécuter, lire par une vue, accès temporaire ou aucun accès.

| Code | Signification | Équivalent PostgreSQL |
| --- | --- | --- |
| **R** | Lecture de toute la table | `SELECT` |
| **W** | Écriture : insertion et mise à jour | `INSERT`, `UPDATE` |
| **I** | Insertion seule : ni lecture, ni modification, ni suppression | `INSERT` |
| **D** | Suppression | `DELETE` |
| **X** | Exécution d'une fonction | `EXECUTE` |
| **V** | Lecture uniquement par une vue (lignes et colonnes limitées) | `SELECT` sur la vue, rien sur la table |
| **T** | Accès temporaire : sur demande motivée, 24 h au plus, journalisé ; validé par le propriétaire de la table et par le RSSI (par le DPO quand le demandeur est le RSSI) | Rôle accordé, puis retiré par un job planifié à l'expiration (PostgreSQL ne retire pas un droit de lui-même) |
| **—** | Aucun accès | — |

## 3. Rôles et comptes

### Personnes

> **En bref** : Les dix rôles tenus par des personnes, de l'interne au prestataire, avec leur mission.

| Code | Rôle | Mission | Métier (fiche projet, § 6) |
| --- | --- | --- | --- |
| SVC | Conseiller service client | Traiter les conversations transférées par l'assistant | Service client |
| ANA | Responsable / analyste du support | Suivre la qualité du support (volumes, transferts, satisfaction) | Service client |
| ML | Data scientist | Évaluer le RAG ; préparer l'entraînement (hors v1) | Équipe data et ML |
| DE | Data engineer | Construire et maintenir le pipeline | Équipe data et ML |
| DBA | Administrateur de la base | Exploiter PostgreSQL (structure, performances, restauration) | Équipe data et ML |
| MKT | Marketing | Exploiter les agrégats de motifs et de satisfaction (hors v1) | Marketing |
| DPO | Délégué à la protection des données | Contrôler la conformité, traiter les demandes de droits | Juridique et DPO |
| RSSI | Responsable de la sécurité | Contrôler la sécurité, enquêter sur un incident | RSSI |
| DIR | Direction | Piloter l'activité | Responsable de traitement (03-roles.md) |
| PRE | Éditeur du SaaS de ticketing | Maintenir son outil | Sous-traitant (03-roles.md) |

### Comptes de service

> **En bref** : Les sept comptes utilisés par des programmes : une fonction chacun, aucune connexion par une personne, un responsable désigné.

| Compte | Fonction | Responsable |
| --- | --- | --- |
| `svc_ingest` | Masquage et pseudonymisation à l'ingestion, chargement du bronze | Équipe data |
| `svc_etl` | Transformations bronze → silver → gold | Équipe data |
| `svc_chatbot` | API d'orchestration : recherche des passages FAQ et CGV | Équipe data |
| `svc_dashboard` | Lecture des agrégats par le tableau de bord | Équipe data |
| `svc_purge` | Suppressions prévues par la [règle de purge](05-purge.md) | Équipe data |
| `svc_audit` | Écriture dans le journal d'accès (insertion seule) | RSSI (propriétaire du journal) |
| `svc_ft` | Fine-tuning (hors v1) | Responsable ML |

## 4. Matrices d'accès aux tables

### 4.1 Personnes × tables

> **En bref** : Ce que chaque rôle peut lire, table par table. Les tables les plus sensibles (C3) ne se lisent que par une vue ou un accès temporaire ; personne n'écrit ni ne supprime.

Aucune personne n'écrit (W) ni ne supprime (D) de données : seuls les comptes de service le font (4.2). Les lignes *(hors v1)* fixent les droits à appliquer à la création de la table.

| Table | Niv. | SVC | ANA | ML | DE | DBA | MKT | DPO | RSSI | DIR | PRE |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `bronze_chat_messages` | C3 | — | — | — | T | — | — | T | T | — | — |
| `bronze_support_emails` | C3 | — | — | — | T | — | — | T | T | — | — |
| `bronze_crm_clients` *(hors v1)* | C3 | — | — | — | — | — | — | T | T | — | — |
| `bronze_kb_documents` | C0 | R | — | R | R | — | — | R | R | — | — |
| `silver_conversations` | C3 | V | V | V | V | — | — | T | T | — | — |
| `silver_clients_pseudo` *(hors v1)* | C3 | — | — | — | — | — | — | T | T | — | — |
| `silver_kb_chunks` | C0 | — | — | R | R | — | — | R | R | — | — |
| `silver_data_access_log` | C2 | — | — | — | — | — | — | R | R | — | — |
| `gold_rag_index` | C0 | — | — | R | R | — | — | — | — | — | — |
| `gold_support_quality` | C1 | V | R | R | R | — | — | R | — | V | — |
| `gold_training_set` *(hors v1)* | C3 | — | — | R¹ | — | — | — | T | — | — | — |
| `gold_marketing_export` *(hors v1)* | C1 | — | — | — | — | — | R | R | — | V | — |

¹ Seulement après la décision de l'ADR-02.

### Vues

> **En bref** : Les vues limitent ce que voit chaque rôle : seulement les lignes et les colonnes utiles à sa mission, sans `client_pseudo`.

À créer dans `sql/02_roles.sql` (C-06). Noms indicatifs.

| Vue | Source | Lignes | Colonnes | Rôles |
| --- | --- | --- | --- | --- |
| `v_conversations_transferees` | `silver_conversations` | `statut = 'transfere_conseiller'` | Toutes sauf `client_pseudo` | SVC |
| `v_conversations_analyse` | `silver_conversations` | Toutes | Toutes sauf `client_pseudo` | ANA, ML |
| `v_conversations_pipeline` | `silver_conversations` | Toutes | Toutes sauf `client_pseudo`, `message_client` et `reponse_assistant` | DE |
| `v_quality_synthese` | `gold_support_quality` | Une ligne par semaine, tous canaux et motifs confondus | `semaine`, `nb_conversations`, `nb_transferts`, `taux_transfert`, `satisfaction_moyenne` | SVC, DIR |
| `v_marketing_direction` | `gold_marketing_export` | Une ligne par mois, tous canaux et motifs confondus | `mois`, `nb_conversations`, `satisfaction_moyenne` | DIR |
| `v_controle_purge` | Tables purgées | Une ligne par table | Nom de la table, nombre de lignes hors délai ; aucun contenu | DPO |

`v_controle_purge` permet au DPO de lancer le contrôle mensuel de la purge (05-purge.md, § 5) sans lire le bronze, où il n'a qu'un accès temporaire.

### Justification des choix

> **En bref** : Pourquoi chaque rôle a ces droits et pas plus : sa mission décide de ce qu'il voit.

- **Conseiller (SVC)** : il ne voit que les conversations qui lui sont transférées, sans `client_pseudo`, qui ne sert à aucune réponse. Il lit la FAQ et les CGV pour répondre, et la synthèse hebdomadaire du support.
- **Analyste (ANA)** : il lit toutes les conversations masquées, sans `client_pseudo`, pour contrôler la qualité des réponses, et le détail des agrégats par canal et par motif.
- **Data scientist (ML)** : il évalue le RAG sur des conversations masquées sans `client_pseudo`. Il lit la FAQ, les CGV, l'index RAG et les agrégats de qualité.
- **Data engineer (DE)** : il construit le pipeline sans lire le texte des clients au quotidien : sa vue exclut le texte libre. Il n'accède au bronze qu'en accès temporaire, pour un diagnostic.
- **DBA** : il administre la base sans lire les données (aucun droit en 4.1). Comme le propriétaire d'une table a tous les droits sur elle, les tables appartiennent à un rôle sans connexion, et le DBA n'est pas superutilisateur (section 5.2). Une restauration ou une intervention d'urgence passe par une élévation temporaire et tracée (`fn_break_glass`, section 5.1).
- **Marketing (MKT)** : il ne reçoit que `gold_marketing_export` (hors v1), jamais de conversation, même masquée. Aucune cellule de moins de 10 conversations n'y figure (02-inventaire.md).
- **Direction (DIR)** : décider ne demande pas de lire les données ; elle lit des synthèses par semaine et par mois.
- **DPO** : il contrôle le journal (R) et les agrégats gold (R : respect des seuils de 5 et 10 conversations fixés dans l'inventaire). Sur les données des clients, il n'a qu'un accès temporaire, pour traiter une demande d'accès ou d'effacement (05-purge.md, § 4).
- **RSSI** : il contrôle le journal (R). Sur les données des clients, il n'a qu'un accès temporaire, pour enquêter sur un incident.
- **FAQ et CGV (C0)** : aucune donnée personnelle ; lisibles par les rôles qui en ont l'usage (SVC pour répondre, ML et DE pour le RAG, DPO et RSSI pour contrôler), fermées aux autres par refus par défaut.
- **Journal d'accès** : lu par le DPO et le RSSI seulement. Le DBA et le DE n'y ont aucun droit, car leurs propres actions y sont enregistrées.
- **Prestataire (PRE)** : aucun accès à l'entrepôt ; il n'a besoin que de son propre outil. Ses obligations dans le SaaS de ticketing (non-réutilisation, non-rétention, localisation) relèvent du contrat (03-roles.md).
- **`bronze_crm_clients` et `silver_clients_pseudo`** (hors v1) : les plus sensibles (identité directe, ou moyen de réidentifier) ; fermées à tous sauf accès temporaire.

### 4.2 Comptes de service × tables

> **En bref** : Seuls les comptes de service écrivent et suppriment. Chacun ne touche que les tables de sa fonction.

| Table | `svc_ingest` | `svc_etl` | `svc_chatbot` | `svc_dashboard` | `svc_purge` | `svc_audit` | `svc_ft` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `bronze_chat_messages` | W | R | — | — | D | — | — |
| `bronze_support_emails` | W | R | — | — | D | — | — |
| `bronze_crm_clients` *(hors v1)* | W | R | — | — | D | — | — |
| `bronze_kb_documents` | W | R | — | — | D | — | — |
| `silver_conversations` | — | R, W | — | — | D | — | — |
| `silver_clients_pseudo` *(hors v1)* | — | R, W | — | — | D | — | — |
| `silver_kb_chunks` | — | R, W | — | — | D | — | — |
| `silver_data_access_log` | — | — | — | — | D | I | — |
| `gold_rag_index` | — | R, W | R | — | D | — | — |
| `gold_support_quality` | — | R, W | — | R | D | — | — |
| `gold_training_set` *(hors v1)* | — | R, W | — | — | D | — | R |
| `gold_marketing_export` *(hors v1)* | — | R, W | — | — | D | — | — |

Points clés :

- `svc_etl` lit les couches sources pour alimenter les suivantes, et lit les tables qu'il met à jour (une mise à jour avec condition exige la lecture).
- `svc_chatbot` ne lit que `gold_rag_index` : aucun accès aux conversations ni au CRM, car la v1 ne fait aucune action sur le compte.
- `svc_purge` est le seul compte qui supprime : durées de 05-purge.md, anciennes versions de la FAQ et des CGV, et demandes d'effacement. Il ne lit aucun contenu : sa lecture se limite, par droit de colonne, aux colonnes de date qui servent de critère et, pour les effacements, à `client_pseudo` (`silver_conversations`, `silver_clients_pseudo`) ou à `conversation_id` (`gold_training_set`, qui n'a pas de `client_pseudo`). Dans le journal, il ne supprime que les lignes de plus d'un an, hors incident ouvert (05-purge.md).
- La clé HMAC de pseudonymisation est dans le KMS du cloud UE, jamais dans la base, le code ou les journaux (02-inventaire.md, § 4). En v1, seul `svc_ingest` l'utilise.

## 5. Droits d'exécution et de structure

### 5.1 Exécution (X) des fonctions

> **En bref** : Les fonctions sensibles (purge, journal, agrégats, accès d'urgence) ne sont exécutées que par un seul compte chacune.

Le masquage et la pseudonymisation s'exécutent dans le service d'ingestion (Presidio, expressions régulières, HMAC), pas dans la base : ils ne demandent aucun droit X. Noms de fonctions indicatifs ; fichiers prévus au backlog, pas encore écrits.

| Fonction | Rôle | Fichier | Seul compte autorisé (X) |
| --- | --- | --- | --- |
| `fn_purge` | Suppressions selon 05-purge.md | `sql/04_purge.sql` (C-13) | `svc_purge` |
| `fn_log_access` | Écriture d'une ligne dans le journal | `sql/03_audit.sql` (C-07) | `svc_audit` |
| `fn_refresh_gold` | Calcul des agrégats gold | `sql/05_gold.sql` (C-16) | `svc_etl` |
| `fn_break_glass` | Élévation temporaire du DBA pour une restauration ou une urgence | `sql/02_roles.sql` (C-06) | DBA |

Règles :

- Le DE écrit et teste les fonctions hors production. En production, seul le compte indiqué les exécute.
- Personne ne lance la purge à la main.
- Personne n'écrit directement dans le journal : seul `svc_audit` y insère des lignes, par `fn_log_access`. Aucun compte ne peut modifier une ligne existante.
- Chaque appel de `fn_break_glass` écrit une ligne dans le journal et déclenche une alerte au RSSI (la base ne l'envoie pas d'elle-même : supervision du journal, à fixer avec C-07) ; le RSSI le revoit sous 24 h.

### 5.2 Connexion, schéma et structure

> **En bref** : Qui peut se connecter à la base, qui possède les tables et qui peut en changer la structure. `PUBLIC` n'a aucun droit.

| Droit | Qui | Règle |
| --- | --- | --- |
| `CONNECT` sur la base | Comptes des personnes (sauf PRE) et comptes de service | Les comptes de service ne servent à aucune connexion interactive |
| `USAGE` sur le schéma | Mêmes comptes | Les couches se distinguent par le préfixe (`bronze_`, `silver_`, `gold_`) ; l'accès se décide table par table et vue par vue (sections 4 et 5.1) |
| Propriété des tables, vues et fonctions | Un rôle propriétaire sans connexion (nom indicatif : `pipeline_owner`) | Le propriétaire d'un objet a tous les droits sur lui, quels que soient les `GRANT` : aucun compte nominatif n'est propriétaire. Le DBA n'est pas superutilisateur |
| `CREATE`, `ALTER`, `DROP` | DBA seul, en endossant le rôle propriétaire le temps d'une migration relue par une autre personne que son auteur | Chaque usage du rôle propriétaire est journalisé et revu par le RSSI ; toute modification de structure de `silver_data_access_log` est validée par le RSSI |
| Droits de `PUBLIC` | Aucun | Retirer les droits par défaut de `PUBLIC` sur la base, le schéma et les fonctions |

## 6. Règle de revue des droits

### Qui vérifie

> **En bref** : Le RSSI pilote la revue, le propriétaire de la table confirme, l'équipe data corrige, le DPO contrôle le RSSI. Personne ne valide ses propres droits.

Répartition conforme à la séparation des tâches de 03-roles.md : le propriétaire décide, l'équipe data applique, le RSSI vérifie.

| Rôle | Responsabilité |
| --- | --- |
| RSSI | Pilote la revue : extrait les droits réels et les compare à la matrice |
| Propriétaire de la table | Confirme que chaque droit reste justifié par une mission, ou demande son retrait |
| Équipe data | Applique les corrections (`GRANT`, `REVOKE`) ; ne décide d'aucun droit |
| DPO | Revoit les accès temporaires et les droits du RSSI |

Personne ne valide ses propres droits : ceux du RSSI sont revus par le DPO, ceux du DPO par le RSSI.

### À quelle fréquence

> **En bref** : Plus un droit est risqué, plus on le revoit souvent : de 3 mois pour les rôles métiers à 24 h pour un départ.

Le guide CNIL (2024, fiche 5 « Gérer les habilitations ») demande une revue au moins annuelle. Le cours rappelle que les droits s'ajoutent quand la tâche change sans être retirés (dérive des droits) : la fréquence augmente donc avec le risque, du trimestre pour les rôles métiers au mois pour les privilèges, et à 24 h pour les départs.

| Objet de la revue | Fréquence | Responsable |
| --- | --- | --- |
| Droits des rôles métiers (SVC, ANA, ML, MKT, DIR) | Tous les **3 mois** | RSSI + propriétaires des tables |
| Droits à privilèges (DBA, DE, DPO, RSSI), comptes de service, droits X et de structure | Tous les **mois** | RSSI ; DPO pour les droits du RSSI |
| Accès temporaires (T) | Expiration automatique à 24 h ; revue de tous les accès du mois | DPO (ceux du DPO : RSSI) |
| Journal d'accès (alertes : lecture massive, accès hors horaires, accès à `silver_clients_pseudo`, appel de `fn_break_glass`) | Alertes en continu ; revue **mensuelle** | RSSI (ses propres accès : DPO) |
| Départ ou changement de poste | Retrait ou adaptation sous **24 h** | Équipe data, sur signal des RH ; contrôle du RSSI |
| Secrets des comptes de service | Tous les **12 mois**, et aussitôt après un incident | RSSI |
| Clé HMAC | Pas de rotation planifiée : une nouvelle clé change tous les pseudonymes. Rotation seulement en cas de compromission ; l'ancienne version est détruite 6 mois après (05-purge.md) | RSSI |

### Comment

> **En bref** : Six étapes : extraire les droits réels, les comparer à la matrice, faire confirmer, corriger, consigner, signaler au DPO.

1. **Extraire** les droits réels (RSSI).
   - Tables et vues :
     `SELECT a.grantee::regrole AS role, c.relname AS objet, a.privilege_type FROM pg_class c CROSS JOIN LATERAL aclexplode(c.relacl) a WHERE c.relkind IN ('r','v') AND c.relname ~ '^(bronze|silver|gold)_|^v_' ORDER BY 1, 2, 3;`
   - Droits de colonne (ceux de `svc_purge`) :
     `SELECT c.relname AS objet, a.attname AS colonne, a.attacl FROM pg_attribute a JOIN pg_class c ON c.oid = a.attrelid WHERE a.attacl IS NOT NULL AND c.relname ~ '^(bronze|silver|gold)_';`
   - Fonctions : `SELECT proname, proacl FROM pg_proc WHERE proname ~ '^fn_';` (une valeur `proacl` vide signifie les droits par défaut, dont `EXECUTE` pour `PUBLIC` : c'est un écart).
2. **Comparer** à la matrice (sections 4 et 5) et lister les écarts : droit en trop, droit manquant, compte inconnu, compte inactif.
3. **Faire confirmer** chaque écart par le propriétaire de la table : maintien justifié ou retrait.
4. **Corriger** (équipe data) sous **5 jours ouvrés**, immédiatement si un accès à des données personnelles n'est pas justifié.
5. **Consigner** la revue : date, relecteur, écarts, décisions, corrections. Trace conservée un an, comme le journal d'accès (05-purge.md).
6. **Signaler au DPO** tout accès injustifié qui a servi (lecture visible dans le journal), pour qualifier une éventuelle violation.

## 7. Options écartées

> **En bref** : Les solutions plus simples que nous avons refusées, et pourquoi.

- **Un seul rôle « data » pour toute l'équipe** : un data engineer n'a pas besoin du texte des clients, et un seul compte compromis donnerait accès à tout.
- **Accès complet de la direction « par confiance »** : l'autorité hiérarchique n'est pas un besoin d'accès ; des synthèses suffisent pour décider.
- **Lecture complète pour le DBA** : un administrateur qui lit le contenu cumule les pouvoirs ; l'élévation temporaire et tracée la remplace.
- **Accès direct des conseillers à `silver_conversations`** : ils verraient toutes les conversations ; la vue les limite aux conversations transférées.
- **Accès permanent du DPO et du RSSI aux données des clients** : leur rôle est de contrôler ; l'accès temporaire motivé suffit et laisse une trace.
- **Accès du prestataire à l'entrepôt** : inutile pour sa mission.
- **Purge ou écriture dans le journal par une personne** : une purge manuelle ou une ligne forgée casserait la traçabilité.
- **Rotation annuelle de la clé HMAC** : elle changerait tous les pseudonymes et casserait les rattachements.
- **Revue annuelle seule** (minimum du guide CNIL de 2024, fiche 5 « Gérer les habilitations ») : trop lente pour les départs et les privilèges ; d'où une revue trimestrielle, mensuelle ou immédiate selon le risque.
