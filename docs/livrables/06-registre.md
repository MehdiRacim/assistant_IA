---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : choix du LLM et de son hébergement tranché (07-hebergement, ADR-01), localisation du SaaS de ticketing vérifiée, et ADR-02 aligné sur la base légale retenue pour l'entraînement"
owner: Mehdi
ia: "Extrait du registre rédigé par Claude (Claude Code) à la demande de Mehdi, à partir de l'inventaire, de la règle de purge, des rôles, de la matrice d'accès et des premières menaces ; bases légales et durées à vérifier et valider par Mehdi"
cadre_legal:
  - "RGPD art. 30 : contenu du registre des activités de traitement"
  - "RGPD art. 6 : bases légales ; art. 7 : conditions du consentement"
  - "RGPD art. 9 : catégories particulières (santé confiée spontanément)"
  - "RGPD art. 35 : analyse d'impact (AIPD) ; lignes directrices WP248 du CEPD (9 critères)"
  - "RGPD art. 44 à 46 : transferts hors UE"
  - "Règlement européen sur l'IA, art. 50 : informer la personne qu'elle échange avec une IA"
---

# Extrait du registre des traitements

Le pipeline sert deux finalités distinctes, qui sont deux traitements au sens du RGPD : **répondre au client** (T1) et **améliorer le modèle** avec ses conversations (T2). T1 repose sur l'exécution du contrat ; T2 ne peut pas s'appuyer sur la même base, car réutiliser une conversation pour entraîner un modèle n'est pas nécessaire pour répondre au client. Nous retenons le **consentement** pour T2 : seules les conversations marquées `consentement_entrainement = 'oui'` pourront y entrer.

Deux traitements annexes du même pipeline (T3 : pilotage de la qualité ; T4 : journalisation des accès) sont résumés en section 4.

## 1. Responsable de traitement

| Rubrique | Contenu |
| --- | --- |
| Responsable de traitement | Nérola Énergie (fictive), représentée par sa direction générale |
| Délégué à la protection des données | DPO de Nérola Énergie (fonction, voir [03-roles](03-roles.md)) |
| Sous-traitants (art. 28) | Éditeur du SaaS de ticketing ; fournisseur du LLM ; hébergeur cloud UE (entrepôt PostgreSQL + pgvector) |
| Date de création de la fiche | 7 décembre 2026 |
| Dernière mise à jour | 8 décembre 2026 |

## 2. T1 : répondre au client

| Rubrique (art. 30.1) | Contenu |
| --- | --- |
| **Finalité** | Répondre aux demandes des clients et des prospects sur le site et l'application à l'aide d'un assistant IA (FAQ, CGV), et transférer à un conseiller quand la demande l'exige (règles R1 à R4) |
| **Base légale** | **Exécution du contrat** (art. 6.1.b) pour les clients ; **mesures précontractuelles prises à la demande de la personne** (art. 6.1.b) pour les prospects (motif `souscription`) |
| **Personnes concernées** | Clients particuliers ; prospects ; conseillers du service client (leurs réponses dans le ticketing) |
| **Catégories de données** | Message du client (texte libre, masqué à l'ingestion) ; réponse de l'assistant ; métadonnées (horodatage, canal, adresse IP en bronze) ; identifiant client pseudonymisé (`client_pseudo`) ; motif, statut, transfert, note de satisfaction |
| **Données sensibles** | Données de santé et de précarité **confiées spontanément** dans le texte : non sollicitées, masquées à l'ingestion, jamais transmises au LLM ni à l'entrepôt en clair. Seul l'indicateur `donnee_sensible_detectee` est gardé, pour déclencher un transfert prioritaire (R2). Voir le point ouvert en section 5 |
| **Destinataires internes** | Conseillers (conversations transférées uniquement, vue `v_conversations_transferees`) ; responsable du service client et analystes (conversations masquées, sans pseudonyme) ; équipe data (colonnes techniques) ; DPO et RSSI (accès temporaire motivé). Détail : [04-matrice-acces](04-matrice-acces.md) |
| **Sous-traitants destinataires** | SaaS de ticketing (texte **avant** masquage) ; fournisseur du LLM (prompt masqué, sans rétention) ; hébergeur cloud UE (entrepôt) |
| **Transferts hors UE** | Aucun visé. **À vérifier** : localisation de l'éditeur du ticketing (les éditeurs du marché sont souvent américains) ; choix du LLM (note d'hébergement S3-01, ADR-01). Si un transfert subsiste : décision d'adéquation (Data Privacy Framework) ou clauses contractuelles types, avec une analyse d'impact du transfert |
| **Durées de conservation** | SaaS de ticketing : 6 mois après la clôture du ticket ; `bronze_chat_messages` et `bronze_support_emails` : 30 jours ; `silver_conversations` : 6 mois ; fournisseur du LLM : aucune conservation. Détail : [05-purge](05-purge.md) |
| **Mesures de sécurité** | Masquage (Presidio + expressions régulières) avant tout stockage et tout appel au LLM ; pseudonymisation HMAC-SHA256, clé dans le KMS ; chiffrement en transit et au repos ; moindre privilège par vues filtrées et revue des droits ; journal d'accès ; filtre de sortie (R5) ; index RAG limité aux documents publics |
| **Information des personnes** | Avant le premier message : le client échange avec une IA (règlement IA, art. 50), ses données sont masquées, il est invité à ne pas écrire de donnée bancaire ni de santé ; lien vers la politique de confidentialité (art. 13) |
| **Droits des personnes** | Accès, rectification, effacement, limitation : auprès du DPO, réponse sous un mois ; conversations retrouvées par `client_pseudo` (05-purge, § 4) |
| **AIPD** | **Requise avant la mise en production.** Au moins trois critères WP248 : usage innovant (IA générative), grande échelle (environ 400 000 clients), données sensibles possibles, personnes vulnérables possibles (précarité) |

## 3. T2 : améliorer le modèle (après la v1)

Ce traitement **n'existe pas en v1** : aucune conversation n'est réutilisée. La fiche est remplie pour décider maintenant de sa base légale et de ses garde-fous, avant toute construction de `gold_training_set`.

| Rubrique (art. 30.1) | Contenu |
| --- | --- |
| **Finalité** | Améliorer l'assistant à partir des conversations passées : évaluation du modèle et, à terme, fine-tuning sur des paires question masquée / réponse validée par un conseiller |
| **Base légale** | **Consentement** (art. 6.1.a), recueilli séparément de la conversation (F9), case non pré-cochée, sans conséquence sur le service, retirable aussi simplement qu'il a été donné (art. 7.3) |
| **Personnes concernées** | Clients et prospects ayant répondu `oui` ; conseillers dont la réponse validée entre dans le jeu (information des salariés) |
| **Catégories de données** | Message du client masqué (`question_masquee`), réponse validée, motif, valeur du consentement et date d'extraction (`gold_training_set`) ; `conversation_id` conservé pour pouvoir retirer un exemple |
| **Données exclues** | Toute conversation avec `donnee_sensible_detectee = 'oui'` ; toute conversation avec `consentement_entrainement` à `non` **ou** `non_recueilli` ; adresse IP ; `client_pseudo` |
| **Destinataires internes** | Responsable ML et data scientists (lecture de `gold_training_set`) ; DPO (accès temporaire, contrôle) |
| **Sous-traitants destinataires** | Selon l'ADR-02 : entraînement sur notre infrastructure UE, ou chez le fournisseur du LLM avec clause de non-réutilisation pour ses propres modèles |
| **Transferts hors UE** | **Aucun accepté** pour ce traitement : le jeu d'entraînement ne quitte pas l'UE |
| **Durées de conservation** | `gold_training_set` : 12 mois au plus après extraction ; retrait d'un exemple dans le mois après le retrait du consentement. Modèle entraîné : remplacé au renouvellement du jeu (limite connue : un modèle déjà entraîné garde la trace des exemples retirés ; voir 05-purge, § 4, et l'ADR-02) |
| **Mesures de sécurité** | Second passage de masquage avant l'entrée dans le jeu ; réponses relues par un conseiller ; tests d'extraction sur le modèle entraîné avant toute mise en service (risque M5 de [08-risques](08-risques.md)) ; accès limité au responsable ML |
| **Décision** | Par la direction (responsable de traitement), après avis du DPO et du RSSI ([03-roles](03-roles.md), RACI) |
| **AIPD** | **Requise avant le premier entraînement**, distincte de celle de T1 : nouvelle finalité, technologie innovante, risque de mémorisation |

### Pourquoi le consentement plutôt que l'intérêt légitime

Le CEPD admet que l'intérêt légitime peut fonder le développement d'un modèle d'IA (avis 28/2024), à condition de passer le test en trois étapes : intérêt légitime, nécessité, mise en balance. Pour T2, la mise en balance penche contre nous :

- **Attentes raisonnables** : un client qui demande pourquoi sa facture a augmenté ne s'attend pas à ce que son message serve à entraîner un modèle.
- **Texte libre** : malgré le masquage, une donnée de santé peut subsister. L'intérêt légitime n'est pas une exception de l'article 9 ; le consentement explicite l'est (art. 9.2.a).
- **Mémorisation** : un modèle peut restituer des fragments de son entraînement (M5) ; le droit d'opposition ne suffirait pas à retirer un exemple d'un modèle déjà entraîné.
- **Preuve** : un consentement horodaté se démontre ; une mise en balance se conteste.

Le coût est un jeu plus petit : dans le jeu fictif, 34 conversations sur 100 sont à `oui`, contre 67 avec un opt-out (`oui` et `non_recueilli`). Il est accepté : la v1 répond par RAG et n'a pas besoin de fine-tuning.

**Conséquence pour le schéma** : la flèche `silver_conversations` → `gold_training_set` du [schéma du pipeline](01-schema-pipeline.md) est étiquetée « opt-out respecté » ; elle devient « consentement `oui` uniquement » (à corriger par Alex).

## 4. Traitements annexes du pipeline

| | T3 : piloter la qualité du support | T4 : journaliser les accès aux données |
| --- | --- | --- |
| **Finalité** | Suivre les volumes, les transferts et la satisfaction ; fournir des agrégats au marketing (après la v1) | Détecter et enquêter sur les accès anormaux aux données |
| **Base légale** | Intérêt légitime (art. 6.1.f) : améliorer le service ; données pseudonymisées puis agrégées | Intérêt légitime (art. 6.1.f), au service de l'obligation de sécurité (art. 32) |
| **Personnes concernées** | Clients, prospects | Salariés et comptes de service ayant accès à l'entrepôt |
| **Données** | `silver_conversations` (colonnes catégorielles) → `gold_support_quality`, `gold_marketing_export` | `silver_data_access_log` : `timestamp`, `user`, `action`, `object`, `rows`, `src` |
| **Destinataires** | Service client (agrégats), direction (agrégats globaux), marketing (agrégats mensuels, seuil 10) | RSSI et DPO, en lecture seule |
| **Durées** | Agrégats : 3 ans (tableau de bord), 2 ans (marketing) | 1 an ; gel des lignes liées à un incident ouvert |
| **Garanties** | Seuils de 5 et 10 conversations par cellule ; aucun texte ni pseudonyme dans les agrégats | Insertion seule (`svc_audit`) ; salariés informés ; aucun usage pour évaluer le travail |

## 5. Points ouverts pour le DPO

- **Données de santé confiées spontanément (T1)** : le masquage les retire de l'entrepôt et du LLM, mais le conseiller les lit dans le SaaS de ticketing lors d'un transfert R2. Si Nérola veut **enregistrer** qu'un client est vulnérable (par exemple sous assistance respiratoire), c'est un traitement distinct, hors de ce pipeline, qui exige un consentement explicite (art. 9.2.a).
- **Localisation du SaaS de ticketing** : à vérifier dans le contrat avant la mise en production (transfert hors UE possible).
- **Preuve du consentement (T2)** : la colonne `consentement_entrainement` ne prouve rien (data stamp). Il faut garder la date, le canal et la version du texte présenté (exigence EX-11 de [09-exigences](09-exigences.md)).

## 6. Options écartées

- **Une seule fiche pour tout le pipeline** : elle mélangerait deux finalités aux bases légales différentes, et masquerait la question de la réutilisation.
- **Exécution du contrat pour T2** : entraîner un modèle n'est pas nécessaire pour répondre au client.
- **Intérêt légitime avec opt-out pour T2** : mise en balance défavorable (section 3) ; la flèche « opt-out respecté » du schéma est abandonnée.
- **Traiter `non_recueilli` comme un accord** : l'absence de réponse n'est pas un consentement (art. 4.11 : acte positif clair).
- **Conditionner l'accès à l'assistant au consentement pour T2** : un consentement forcé n'est pas libre (art. 7.4).
- **Consentement pour T1** : le client pourrait le retirer en pleine conversation, alors que la réponse est nécessaire au contrat ; base inadaptée.
- **Pas d'AIPD pour T1 « car les données sont masquées »** : le texte brut existe dans le SaaS de ticketing, et le masquage n'est jamais parfait.
