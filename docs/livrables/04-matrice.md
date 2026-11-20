---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : noms de tables et de colonnes confirmés dans l'inventaire (Mehdi), rôles de gouvernance fixés (Alex, 03-roles.md)"
owner: Kevin
ia: "Matrice et règle de revue rédigées avec l'aide de Claude, puis vérifiées point par point ; logique des droits à relire et valider par Kevin"
---

# Matrice d'accès et revue des droits

## 1. Principes

- **Moindre privilège** : chaque rôle reçoit le niveau d'accès minimal nécessaire à sa mission (par exemple la lecture seule plutôt que l'écriture).
- **Séparation des tâches** : celui qui administre l'infrastructure ne lit pas le contenu ; celui qui contrôle les journaux ne peut pas les modifier ; personne ne valide ses propres droits.
- **Plus la donnée est proche du brut, moins il y a d'accès** : bronze quasi fermé, silver filtré par des vues, gold ouvert aux métiers.
- **Les conversations ne sont lues que par des vues filtrées** : aucun rôle ne lit directement `silver_conversations`. Les tables bronze et les tables de correspondance ne sont accessibles qu'en accès temporaire.
- **Tout accès à des données personnelles est journalisé** dans `silver_data_access_log`.
- **Les comptes humains sont nominatifs** (un compte par personne). Chaque compte de service correspond à une seule fonction et n'a aucune connexion interactive.
- **Les fonctions sensibles** (purge, journal) ne sont exécutables que par leur compte de service.

## 2. Codes utilisés

| Code | Signification | Équivalent PostgreSQL |
| --- | --- | --- |
| **R** | Read : lecture complète de la table | `SELECT` |
| **W** | Write : écriture (insertion, mise à jour) | `INSERT`, `UPDATE` |
| **D** | Delete : suppression | `DELETE` |
| **X** | eXecute : exécution d'une fonction ou d'une procédure | `EXECUTE` |
| **I** | Insert-only : insertion seule, ni lecture, ni modification, ni suppression | `INSERT` |
| **V** | View : lecture uniquement via une vue filtrée ou agrégée (colonnes et lignes limitées) | `SELECT` sur une vue |
| **T** | Temporaire : sur demande motivée, 24 h maximum, journalisé ; validé par le propriétaire des données et le RSSI (par le DPO quand le demandeur est le RSSI) | Rôle temporaire retiré à l'expiration |
| **—** | Aucun accès | — |

## 3. Rôles

### Comptes humains

| Code | Rôle | Mission | Part du dossier |
| --- | --- | --- | --- |
| SVC | Conseiller service client | Traiter les conversations transférées par le chatbot | Métiers : Service client |
| ANA | Responsable / analyste support | Suivre la qualité du support (volumes, transferts, satisfaction) | Métiers : Service client |
| ML | Data scientist / ML | Évaluer le RAG, préparer l'entraînement (hors v1) | Métiers : Équipe data / ML |
| DE | Data engineer | Construire et maintenir le pipeline | Équipe data / ML |
| DBA | Admin plateforme / DBA | Exploiter PostgreSQL (sauvegardes, performances, structure) | Équipe data / ML |
| MKT | Marketing | Exploiter les agrégats de motifs et de satisfaction | Métiers : Marketing |
| DPO | Délégué à la protection des données | Contrôler la conformité, traiter les demandes de droits | Métiers : DPO, RSSI |
| RSSI | Responsable sécurité | Contrôler la sécurité, enquêter sur les incidents | Métiers : DPO, RSSI |
| DIR | Direction | Piloter l'activité | Hors pipeline |
| PRE | Prestataire (éditeur du SaaS de ticketing, maintenance) | Maintenir son outil | Externe |

### Comptes de service (aucune connexion humaine)

| Compte | Fonction |
| --- | --- |
| `svc_ingest` | Masquage et pseudonymisation à l'ingestion, chargement du bronze |
| `svc_etl` | Transformations bronze → silver → gold |
| `svc_chatbot` | API d'orchestration du chatbot (recherche des passages FAQ et CGV) |
| `svc_dashboard` | Alimentation du tableau de bord support |
| `svc_purge` | Suppression selon `05-purge.md` |
| `svc_audit` | Écriture dans le journal d'accès (insertion seule) |
| `svc_ft` | Fine-tuning (hors v1) |

## 4. Matrices d'accès aux tables

### 4.1 Comptes humains × tables

Personne n'a d'écriture (W) ni de suppression (D) sur les données : elles passent uniquement par les comptes de service (4.2). Les lignes *(hors v1)* donnent les droits à appliquer à la création de la table ; `gold_training_set` ne s'ouvre à ML qu'après décision de l'ADR-02.

| Table | SVC | ANA | ML | DE | DBA | MKT | DPO | RSSI | DIR | PRE |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `bronze_chat_messages` | — | — | — | T | — | — | T | T | — | — |
| `bronze_support_emails` | — | — | — | T | — | — | T | T | — | — |
| `bronze_crm_clients` *(hors v1)* | — | — | — | — | — | — | T | T | — | — |
| `bronze_kb_documents` | R | — | R | R | — | — | R | R | — | — |
| `silver_conversations` | V | V | V | V | — | — | T | T | — | — |
| `silver_clients_pseudo` *(hors v1)* | — | — | — | — | — | — | T | T | — | — |
| `silver_kb_chunks` | — | — | R | R | — | — | R | R | — | — |
| `silver_data_access_log` | — | — | — | — | — | — | R | R | — | — |
| `gold_rag_index` | — | — | R | R | — | — | — | — | — | — |
| `gold_support_quality` | V | R | R | R | — | — | R | — | V | — |
| `gold_training_set` *(hors v1)* | — | — | R | — | — | — | T | — | — | — |
| `gold_marketing_export` *(hors v1)* | — | — | — | — | — | R | R | — | V | — |

### Vues associées (définies dans `sql/02_roles.sql`, noms indicatifs)

| Vue | Table source | Contenu autorisé | Rôles |
| --- | --- | --- | --- |
| `v_conversations_transferees` | `silver_conversations` | Uniquement les conversations transférées à un conseiller ; sans colonne d'identification technique (IP, identifiant client pseudonymisé) | SVC |
| `v_conversations_analyse` | `silver_conversations` | Conversations masquées ; sans colonne d'identification technique (IP, identifiant client pseudonymisé) | ANA, ML |
| `v_conversations_pipeline` | `silver_conversations` | Colonnes techniques (statuts, horodatages, motif) ; sans texte libre | DE |
| `v_quality_synthese` | `gold_support_quality` | Indicateurs globaux (volume, taux de transfert, satisfaction) ; sans détail par canal ni par motif | SVC, DIR |
| `v_marketing_direction` | `gold_marketing_export` | Agrégats globaux | DIR |

Les noms de colonnes exacts (les 13 colonnes du data stamp) seront alignés sur l'inventaire de Mehdi.

### Justification des choix

- **Service client** : il ne voit que les conversations qui lui sont transférées, sans identifiant technique, car ils ne servent à aucune réponse. Il lit les FAQ et CGV pour répondre aux clients et les indicateurs de synthèse du support.
- **Analyste support** : il lit les conversations masquées via une vue pour contrôler la qualité des réponses, et le détail des agrégats par canal et par motif. Il n'a aucun identifiant technique.
- **Data engineer** : il construit le pipeline mais n'a pas besoin de lire le texte des clients au quotidien. Il voit les colonnes techniques ; l'accès au texte est temporaire (T), pour un diagnostic.
- **DBA** : il administre la base sans lire les données métier. Les sauvegardes sont automatiques (service PostgreSQL managé) et il ne lit pas leur contenu. Une restauration ou une intervention d'urgence passe par un accès exceptionnel (« break-glass », voir 5.1), avec compte dédié, alerte au RSSI et journalisation.
- **Data scientist** : il travaille sur des conversations masquées sans identifiant. Il lit les FAQ, les CGV, l'index RAG et les agrégats de qualité pour évaluer le RAG. `gold_training_set` n'est ouvert qu'après la décision de l'ADR-02.
- **Marketing** : il ne reçoit que des agrégats, jamais de conversation, même masquée. `svc_etl` construit `gold_marketing_export` sans groupe de moins de 10 clients (seuil proposé, à valider avec Mehdi).
- **Direction** : le pouvoir de décision ne donne pas accès aux données. Elle lit uniquement des indicateurs agrégés.
- **FAQ et CGV** : ces tables ne contiennent aucune donnée personnelle. Elles sont lisibles par les rôles qui en ont l'usage (SVC pour répondre, DE et ML pour le RAG, DPO et RSSI pour contrôler) et fermées aux autres.
- **DPO et RSSI** : ils contrôlent, donc ils lisent les journaux (R). Sur les données de clients, ils n'ont qu'un accès temporaire motivé (T). Le DPO a besoin de `silver_clients_pseudo` pour traiter les demandes de droits (accès, effacement). Le RSSI en a besoin pour enquêter sur un incident.
- **Journal d'accès** : réservé au DPO et au RSSI en lecture seule. Le DBA et le DE ne peuvent ni le lire ni le modifier, car leurs propres actions y sont enregistrées.
- **Prestataire** : aucun accès à l'entrepôt. Il agit uniquement dans son propre SaaS. Tout test de sa part se fait sur des données fictives.
- **`bronze_crm_clients` et `silver_clients_pseudo`** : ces deux tables sont hors v1. Elles sont les plus sensibles (identité directe, ou correspondance permettant de réidentifier), donc fermées à tous sauf accès temporaire.

### 4.2 Comptes de service × tables

| Table | `svc_ingest` | `svc_etl` | `svc_chatbot` | `svc_dashboard` | `svc_purge` | `svc_audit` | `svc_ft` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `bronze_chat_messages` | W | R | — | — | D | — | — |
| `bronze_support_emails` | W | R | — | — | D | — | — |
| `bronze_crm_clients` *(hors v1)* | W | R | — | — | D | — | — |
| `bronze_kb_documents` | W | R | — | — | — | — | — |
| `silver_conversations` | — | R, W | — | — | D | — | — |
| `silver_clients_pseudo` *(hors v1)* | — | R, W | — | — | D | — | — |
| `silver_kb_chunks` | — | R, W | — | — | — | — | — |
| `silver_data_access_log` | — | — | — | — | — | I | — |
| `gold_rag_index` | — | R, W | R | — | — | — | — |
| `gold_support_quality` | — | R, W | — | R | D | — | — |
| `gold_training_set` *(hors v1)* | — | R, W | — | — | D | — | R |
| `gold_marketing_export` *(hors v1)* | — | R, W | — | — | D | — | — |

`svc_etl` lit les couches sources pour alimenter les couches suivantes, et lit les tables qu'il met à jour (une mise à jour conditionnelle exige la lecture).

Points clés :
- `svc_chatbot` ne lit que `gold_rag_index` : il n'a aucun accès aux conversations ni au CRM, car la v1 ne fait aucune action sur le compte.
- `svc_purge` supprime (D) mais ne lit aucun contenu : son droit de lecture se limite aux colonnes de date servant de critère de purge.
- La clé HMAC de pseudonymisation est dans une variable d'environnement de `svc_ingest`, jamais dans la base ni dans le code.

## 5. Droits d'exécution et de structure

### 5.1 Exécution (X) des fonctions

Le masquage et la pseudonymisation s'exécutent dans le service d'ingestion (Presidio, regex, HMAC), pas dans la base : aucun droit X n'est à prévoir pour eux. Noms de fonctions indicatifs, à aligner sur `sql/`.

| Fonction | Rôle | Fichier | Seul compte autorisé (X) |
| --- | --- | --- | --- |
| `fn_purge` | Suppression selon `05-purge.md` | `sql/04_purge.sql` | `svc_purge` |
| `fn_log_access` | Écriture d'une ligne dans le journal | `sql/03_audit.sql` | `svc_audit` |
| `fn_refresh_gold` | Calcul des agrégats gold | `sql/05_gold.sql` | `svc_etl` |
| `fn_break_glass` | Accès d'urgence | `sql/02_roles.sql` | DBA |

Règles :
- Le DE développe les fonctions en environnement de test. En production, seul le compte indiqué les exécute.
- Aucun humain ne lance la purge à la main.
- Personne ne peut écrire ni forger une ligne du journal : seule `fn_log_access` y écrit.
- Chaque appel de `fn_break_glass` déclenche une alerte au RSSI et une ligne dans le journal ; le RSSI en fait la revue a posteriori sous 24 h.

### 5.2 Connexion, schéma et structure

| Droit | Qui | Règle |
| --- | --- | --- |
| `CONNECT` sur la base | Tous les comptes humains sauf PRE, et les comptes de service | Les comptes de service ne servent à aucune connexion interactive |
| `USAGE` sur le schéma | Mêmes comptes | Les couches se distinguent par le préfixe des tables (`bronze_`, `silver_`, `gold_`) ; l'accès réel se décide table par table et vue par vue (sections 4 et 5.1) |
| `CREATE` / `ALTER` / `DROP` (DDL) | DBA, via migration validée par une autre personne que son auteur | Aucun DDL pour les autres rôles ; toute modification de `silver_data_access_log` est validée par le RSSI |
| `PUBLIC` | Aucun droit | Retirer les droits par défaut de `PUBLIC` sur la base, le schéma et les fonctions |

## 6. Règle de revue des droits

### Qui vérifie

| Rôle | Responsabilité |
| --- | --- |
| Propriétaire des données | Confirme que chaque droit reste justifié par une mission |
| RSSI | Extrait les droits réels, les compare à la matrice et corrige les écarts |
| DPO | Contrôle par échantillon les accès aux données personnelles et les accès temporaires |

Personne ne valide ses propres droits : les droits et les accès du RSSI sont revus par le DPO, et inversement. Les noms des personnes sont fixés dans `03-roles.md`.

### À quelle fréquence

| Objet de la revue | Fréquence | Responsable |
| --- | --- | --- |
| Droits standards (tous les rôles de la section 4.1) | Tous les **3 mois** | Propriétaire des données + RSSI |
| Droits à privilèges (DBA, DE, DPO, RSSI), comptes de service, droits X et DDL | Tous les **mois** | RSSI, contre-contrôle DPO |
| Accès temporaires (T) | Expiration automatique à 24 h ; revue de tous les accès du mois | DPO (ceux du DPO sont revus par le RSSI) |
| Journal d'accès (alertes : lecture massive, accès hors horaires, accès à `silver_clients_pseudo`, appel de `fn_break_glass`) | Alertes en continu ; revue **mensuelle** | RSSI (ses propres accès sont revus par le DPO) |
| Départ ou changement de poste | Retrait ou adaptation sous **24 h** | RSSI, sur signal des RH |
| Secrets des comptes de service | Tous les **12 mois**, ou immédiatement après un incident | RSSI |
| Clé HMAC de pseudonymisation | Pas de rotation planifiée : son remplacement change tous les pseudonymes. Remplacement uniquement en cas de compromission, avec recalcul des pseudonymes | RSSI, avec Mehdi |

### Comment

1. Extraire les droits réels sur les tables et les vues :
   `SELECT a.grantee::regrole AS role, c.relname AS objet, a.privilege_type FROM pg_class c CROSS JOIN LATERAL aclexplode(c.relacl) a WHERE c.relkind IN ('r','v') AND c.relname ~ '^(bronze|silver|gold)_|^v_' ORDER BY 1, 2, 3;`
   Puis sur les fonctions : `SELECT proname, proacl FROM pg_proc WHERE proname ~ '^fn_';` (une valeur `proacl` vide signifie les droits par défaut, donc un écart).
2. Comparer ces extractions à la matrice (sections 4 et 5) et lister les écarts : droit en trop, droit manquant, compte inconnu, compte inactif.
3. Le propriétaire des données confirme ou supprime chaque droit à privilèges.
4. Corriger sous **5 jours ouvrés** (immédiatement si un accès aux données personnelles n'est pas justifié).
5. Consigner la revue : date, relecteur, écarts, décisions, corrections. Cette trace est conservée un an.
6. Si un accès injustifié a pu servir (lecture réelle dans le journal), le signaler au DPO pour qualifier une éventuelle violation.

## 7. Options écartées

- **Un seul rôle « data » pour toute l'équipe** : un data engineer n'a pas besoin du texte des clients, et le moindre compte compromis donnerait accès à tout.
- **Accès complet au directeur « par confiance »** : l'autorité hiérarchique n'est pas un besoin métier ; les indicateurs agrégés suffisent à décider.
- **Lecture complète pour le DBA** : un administrateur technique qui lit le contenu cumule les pouvoirs ; le break-glass tracé le remplace.
- **Accès direct des conseillers aux tables silver** : il leur donnerait toutes les conversations. Les vues filtrées limitent aux conversations transférées.
- **Accès permanent du DPO et du RSSI aux données personnelles** : leur rôle est de contrôler. L'accès temporaire motivé suffit et laisse une trace.
- **Accès du prestataire à l'entrepôt** : inutile pour sa mission et impossible à auditer comme celui d'un salarié.
- **Droit d'exécuter la purge ou le journal pour les humains** : une purge manuelle ou une ligne de journal forgée casserait la traçabilité ; seuls les comptes de service y accèdent.
- **Rotation annuelle de la clé HMAC** : elle changerait tous les pseudonymes et casserait les rattachements.
- **Revue annuelle seule** : trop lente pour les départs et les privilèges ; d'où trimestriel, mensuel et immédiat selon le risque.