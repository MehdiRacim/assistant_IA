---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : noms de tables et de colonnes confirmés dans l'inventaire (Mehdi), rôles de gouvernance fixés (Alex, 03-roles.md)"
owner: Kevin
ia: "Matrice et règle de revue amélioré avec l'aide de Claude "
---

# Matrice d'accès et revue des droits

## 1. Principes

- **Moindre privilège** : chaque rôle reçoit le minimum nécessaire à sa mission, rien de plus.
- **Besoin d'en connaître** : la fonction ne suffit pas, le droit doit être justifié par une tâche.
- **Séparation des tâches** : celui qui administre l'infrastructure ne lit pas le contenu ; celui qui contrôle les journaux ne peut pas les modifier ; personne ne valide ses propres droits.
- **Plus la donnée est proche du brut, moins il y a d'accès** : bronze quasi fermé, silver filtré par des vues, gold ouvert aux métiers.
- **Aucun accès direct aux tables par les métiers** : lecture via des vues filtrées ou des tableaux de bord.
- **Tout accès à des données personnelles est journalisé** dans `silver_data_access_log`.
- **Les comptes sont nominatifs**. Seuls les comptes de service sont partagés par fonction, et ils n'ont aucun accès interactif.

## 2. Rôles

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
| `svc_ingest` | Masquage à l'ingestion et chargement du bronze |
| `svc_etl` | Transformations bronze → silver → gold |
| `svc_chatbot` | API d'orchestration du chatbot (recherche des passages FAQ et CGV) |
| `svc_dashboard` | Alimentation du tableau de bord support |
| `svc_purge` | Suppression selon `05-purge.md` |
| `svc_audit` | Écriture dans le journal d'accès (insertion seule) |
| `svc_ft` | Fine-tuning (hors v1) |

## 3. Matrice : comptes humains × tables

| Code | Sens |
| --- | --- |
| **L** | Lecture complète de la table |
| **V** | Lecture uniquement via une vue filtrée ou agrégée (colonnes et lignes limitées) |
| **T** | Accès temporaire : sur demande motivée, 24 h maximum, validé par le propriétaire des données et le RSSI, journalisé |
| **—** | Aucun accès |

Personne n'a d'écriture directe sur les données : les écritures passent uniquement par les comptes de service (section 4).

| Table | SVC | ANA | ML | DE | DBA | MKT | DPO | RSSI | DIR | PRE |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `bronze_chat_messages` | — | — | — | T | — | — | T | T | — | — |
| `bronze_support_emails` | — | — | — | T | — | — | T | T | — | — |
| `bronze_crm_clients` *(hors v1)* | — | — | — | — | — | — | T | T | — | — |
| `bronze_kb_documents` | L | L | L | L | — | L | L | L | L | — |
| `silver_conversations` | V | V | V | V | — | — | T | T | — | — |
| `silver_clients_pseudo` *(hors v1)* | — | — | — | — | — | — | T | T | — | — |
| `silver_kb_chunks` | L | L | L | L | — | L | L | L | L | — |
| `silver_data_access_log` | — | — | — | — | — | — | L | L | — | — |
| `gold_rag_index` | — | — | L | L | — | — | — | — | — | — |
| `gold_support_quality` | V | L | L | L | — | — | L | — | V | — |
| `gold_training_set` *(hors v1)* | — | — | L | — | — | — | T | — | — | — |
| `gold_marketing_export` *(hors v1)* | — | — | — | — | — | L | L | — | V | — |

### Vues associées (définies dans `sql/02_roles.sql`)

| Vue | Table source | Contenu autorisé | Rôles |
| --- | --- | --- | --- |
| `v_conversations_transferees` | `silver_conversations` | Uniquement les conversations transférées au conseiller, sans IP ni identifiant pseudonymisé | SVC |
| `v_conversations_analyse` | `silver_conversations` | Conversations masquées, sans IP ni identifiant client pseudonymisé, pour analyse et évaluation | ANA, ML |
| `v_conversations_pipeline` | `silver_conversations` | Colonnes techniques (statuts, horodatages, motif), sans texte libre | DE |
| `v_quality_equipe` | `gold_support_quality` | Agrégats de l'équipe du conseiller | SVC |
| `v_quality_direction` | `gold_support_quality` | Agrégats globaux, sans détail par conseiller | DIR |
| `v_marketing_direction` | `gold_marketing_export` | Agrégats globaux | DIR |

Les noms de colonnes exacts (les 13 colonnes du data stamp) seront alignés sur l'inventaire de Mehdi.

### Justification des choix

- **Service client** : il ne voit que les conversations qui lui sont transférées. Les IP et les pseudonymes ne servent à aucune réponse.
- **Data engineer** : il construit le pipeline, mais n'a pas besoin de lire le texte des clients au quotidien. Il voit les colonnes techniques ; l'accès au texte est temporaire pour un diagnostic.
- **DBA** : il administre la base sans lire les données métier. S'il doit intervenir en urgence, c'est un accès exceptionnel (« break-glass ») avec compte dédié, alerte au RSSI et journalisation.
- **Data scientist** : il travaille sur des conversations sans identifiant. `gold_training_set` reste fermé en v1 tant que l'ADR-02 n'est pas tranché.
- **Marketing** : il ne reçoit que des agrégats (aucun groupe de moins de 10 clients) et jamais de conversation, même masquée.
- **Direction** : le pouvoir de décision ne donne pas accès aux données. Elle lit des tableaux de bord agrégés.
- **DPO et RSSI** : ils contrôlent, donc ils lisent les journaux (`L`). Sur les données de clients, ils n'ont qu'un accès temporaire motivé. Le DPO a besoin de `silver_clients_pseudo` pour traiter les demandes de droits (accès, effacement). Le RSSI en a besoin pour enquêter sur un incident.
- **Journal d'accès** : réservé au DPO et au RSSI en lecture seule. Le DBA et le DE ne peuvent ni le lire ni le modifier, car ils sont les personnes contrôlées.
- **Prestataire** : aucun accès à l'entrepôt. Il agit uniquement dans son propre SaaS. Tout test de sa part se fait sur des données fictives.
- **`bronze_crm_clients` et `silver_clients_pseudo`** : ces deux tables sont hors v1. Elles sont les plus sensibles (identité directe, ou correspondance permettant de réidentifier), donc fermées à tous sauf accès temporaire.

## 4. Matrice : comptes de service × tables

| Table | `svc_ingest` | `svc_etl` | `svc_chatbot` | `svc_dashboard` | `svc_purge` | `svc_audit` | `svc_ft` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `bronze_chat_messages` | E | L | — | — | P | — | — |
| `bronze_support_emails` | E | L | — | — | P | — | — |
| `bronze_crm_clients` *(hors v1)* | E | L | — | — | P | — | — |
| `bronze_kb_documents` | E | L | — | — | — | — | — |
| `silver_conversations` | — | E | — | — | P | — | — |
| `silver_clients_pseudo` *(hors v1)* | — | E | — | — | P | — | — |
| `silver_kb_chunks` | — | E | — | — | — | — | — |
| `silver_data_access_log` | — | — | — | — | — | I | — |
| `gold_rag_index` | — | E | L | — | — | — | — |
| `gold_support_quality` | — | E | — | L | P | — | — |
| `gold_training_set` *(hors v1)* | — | E | — | — | P | — | L |
| `gold_marketing_export` *(hors v1)* | — | E | — | — | P | — | — |

Codes : **E** = écriture (insertion, mise à jour), **L** = lecture, **P** = suppression (purge), **I** = insertion seule (aucune lecture, aucune modification, aucune suppression), **—** = aucun accès.

Points clés :
- `svc_chatbot` ne lit que `gold_rag_index` : il n'a aucun accès aux conversations ni au CRM, car la v1 ne fait aucune action sur le compte.
- `svc_purge` peut supprimer mais ne lit aucun contenu.
- La clé HMAC de pseudonymisation est dans une variable d'environnement de `svc_ingest`, jamais dans la base ni dans le code.

## 5. Règle de revue des droits

### Qui vérifie

| Rôle | Responsabilité |
| --- | --- |
| Propriétaire des données | Confirme que chaque droit reste justifié par une mission |
| RSSI | Extrait les droits réels, les compare à la matrice et corrige les écarts |
| DPO | Contrôle par échantillon les accès aux données personnelles et les accès temporaires |

Personne ne valide ses propres droits : les droits du RSSI sont revus par le DPO, et inversement. Les noms des personnes sont fixés dans `03-roles.md`.

### À quelle fréquence

| Objet de la revue | Fréquence | Responsable |
| --- | --- | --- |
| Droits standards (tous les rôles de la section 3) | Tous les **3 mois** | Propriétaire des données + RSSI |
| Droits à privilèges (DBA, DE, DPO, RSSI) et comptes de service | Tous les **mois** | RSSI, contre-contrôle DPO |
| Accès temporaires (`T`) | Expiration automatique à 24 h ; revue de tous les accès du mois | DPO |
| Journal d'accès (alertes : lecture massive, accès hors horaires, accès à `silver_clients_pseudo`) | Alertes en continu ; revue **mensuelle** | RSSI |
| Départ ou changement de poste | Retrait ou adaptation sous **24 h** | RSSI, sur signal des RH |
| Rotation de la clé HMAC et des secrets des comptes de service | Tous les **12 mois**, ou immédiatement après un incident | RSSI |

### Comment

1. Extraire les droits réels, par exemple : `SELECT grantee, table_schema, table_name, privilege_type FROM information_schema.role_table_grants WHERE table_schema IN ('bronze','silver','gold') ORDER BY grantee, table_name;`
2. Comparer cette extraction à la matrice (sections 3 et 4) et lister les écarts : droit en trop, droit manquant, compte inconnu, compte inactif.
3. Le propriétaire des données confirme ou supprime chaque droit à privilèges.
4. Corriger sous **5 jours ouvrés** (immédiat si un accès aux données personnelles n'est pas justifié).
5. Consigner la revue : date, relecteur, écarts, décisions, corrections. Cette trace est conservée un an.
6. Si un accès injustifié a pu servir (lecture réelle dans le journal), le signaler au DPO pour la qualification d'une éventuelle violation.

## 6. Options écartées

- **Un seul rôle « data » pour toute l'équipe** : un data engineer n'a pas besoin du texte des clients, et le moindre compte compromis donnerait tout.
- **Accès complet au directeur « par confiance »** : l'autorité hiérarchique n'est pas un besoin métier ; les agrégats suffisent à décider.
- **Lecture complète pour le DBA** : un administrateur technique qui lit le contenu cumule les pouvoirs ; le break-glass tracé le remplace.
- **Accès direct des conseillers aux tables silver** : il leur donnerait toutes les conversations. Les vues filtrées limitent aux conversations transférées.
- **Accès permanent du DPO et du RSSI aux données personnelles** : leur rôle est de contrôler. L'accès temporaire motivé suffit et laisse une trace.
- **Accès du prestataire à l'entrepôt** : inutile pour sa mission et impossible à auditer comme celui d'un salarié.
- **Revue annuelle seule** : trop lente pour les départs et les privilèges ; d'où trimestriel, mensuel et immédiat selon le risque.