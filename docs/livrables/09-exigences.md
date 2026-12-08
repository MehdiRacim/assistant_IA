---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : niveaux de risque validés dans l'analyse complète (S4-01, Kevin), choix du LLM tranché (ADR-01) et option d'entraînement tranchée (ADR-02)"
owner: Mehdi
ia: "Exigences rédigées par Claude (Claude Code) à la demande de Mehdi, à partir des premières menaces (08-risques), du registre, de la règle de purge, de l'inventaire et de la matrice d'accès ; formulation, seuils et priorités à relire et valider par Mehdi"
cadre_legal:
  - "RGPD art. 5.1.c et 5.1.e : minimisation, limitation de la conservation"
  - "RGPD art. 7 : conditions du consentement ; art. 12 à 21 : droits des personnes"
  - "RGPD art. 25 et 32 : protection des données dès la conception, sécurité"
  - "RGPD art. 28 : contrat avec les sous-traitants ; art. 33 : notification d'une violation sous 72 h"
  - "RGPD art. 35 : analyse d'impact"
  - "Règlement européen sur l'IA, art. 50 : transparence envers les personnes qui échangent avec une IA"
  - "CEPD, avis 28/2024 : anonymat d'un modèle entraîné sur des données personnelles"
---

# Exigences

Chaque exigence répond à un risque de l'[analyse de risques](08-risques.md) (M1 à M8) ou à une règle déjà fixée dans le dossier, et dit comment on vérifie qu'elle est tenue. Quatre exigences portent l'essentiel de la protection : **masquer avant tout** (EX-01), **ne rien laisser au fournisseur du LLM** (EX-05), **purger automatiquement** (EX-08) et **n'entraîner que sur consentement** (EX-11, EX-13).

**Priorité** : **Must** = bloquant pour la mise en production de la v1 ; **Should** = attendu en v1, une dérogation se justifie par écrit ; **Avant T2** = condition préalable au premier entraînement (hors v1).

## 1. Masquage et minimisation

| Id | Exigence | Risque | Vérification | Prio | Code |
| --- | --- | --- | --- | --- | --- |
| EX-01 | Tout texte client est masqué **avant** d'être stocké, journalisé ou envoyé au LLM : courriel, téléphone, IBAN, adresse, numéro de contrat, identifiant de connexion, mentions de santé et de précarité | M1 | Test automatique : 0 donnée personnelle en clair après masquage sur les 100 conversations du CSV et sur au moins 50 cas pièges (IBAN avec espaces ou faute de frappe, maladie sans mot-clé, numéro en toutes lettres) | Must | C-04, C-14 |
| EX-02 | Avant le premier message, le client est informé qu'il échange avec une IA, que ses données sont masquées, et invité à ne pas écrire de donnée bancaire ni de santé | M1 | Capture du widget en recette ; texte validé par le DPO | Must | C-17 |
| EX-03 | Les pièces jointes des courriels ne sont pas ingérées ; l'adresse IP reste en bronze et n'est jamais copiée en silver ; l'adresse courriel est remplacée par un pseudonyme | M1, M8 | Contrôle du schéma : aucune colonne de pièce jointe ni d'IP en silver et gold (02-inventaire) | Must | C-02 |
| EX-04 | La clé HMAC de pseudonymisation est dans le KMS, lisible par `svc_ingest` seul ; elle n'apparaît ni dans le code, ni dans l'entrepôt, ni dans les journaux | M8 | Recherche de secret dans le dépôt Git ; revue mensuelle des droits sur le KMS (04-matrice-acces, § 6) | Must | C-05 |

## 2. Fournisseurs et hébergement

| Id | Exigence | Risque | Vérification | Prio | Code |
| --- | --- | --- | --- | --- | --- |
| EX-05 | Le contrat du fournisseur du LLM interdit toute **conservation** des prompts et des réponses (y compris une conservation pour la détection d'abus) et toute **réutilisation** pour entraîner ses propres modèles ; le traitement a lieu dans l'UE | M1, M6 | Clauses présentes au contrat avant la mise en production ; option « zéro conservation » activée et vérifiée dans la console du fournisseur | Must | C-10 |
| EX-06 | Le contrat du SaaS de ticketing fixe l'hébergement dans l'UE, une conservation de 6 mois après la clôture du ticket, et un accès du support de l'éditeur sur demande de Nérola, journalisé | M6 | Clauses au contrat ; paramètre de rétention vérifié dans l'outil | Must | — |
| EX-07 | Aucun transfert hors UE sans décision d'adéquation ou clauses contractuelles types, accompagnées d'une analyse d'impact du transfert ; aucun transfert pour le jeu d'entraînement (T2) | M6 | Registre à jour (06-registre) ; liste des sous-traitants ultérieurs de chaque fournisseur | Must | — |

## 3. Conservation

| Id | Exigence | Risque | Vérification | Prio | Code |
| --- | --- | --- | --- | --- | --- |
| EX-08 | Les durées de [05-purge](05-purge.md) sont appliquées par un job nocturne sous `svc_purge` ; aucune purge manuelle | M8 | Contrôle mensuel du DPO par `v_controle_purge` : 0 ligne hors délai | Must | C-13 |
| EX-09 | Les sauvegardes expirent en 35 jours au plus : une donnée purgée n'est plus restaurable au-delà | M8 | Politique de sauvegarde de l'hébergeur ; test de restauration trimestriel | Must | — |
| EX-10 | Les journaux applicatifs de l'API ne contiennent aucun texte de message, même masqué ; ils sont conservés 30 jours | M1 | Test : un message piège ne laisse aucune trace dans les journaux | Should | C-12 |

## 4. Consentement et droits des personnes

| Id | Exigence | Risque | Vérification | Prio | Code |
| --- | --- | --- | --- | --- | --- |
| EX-11 | Le choix de réutilisation est recueilli à part, par une case non pré-cochée, sans effet sur le service, retirable en un clic ; on en garde la **preuve** : date, canal, version du texte présenté | M5 | Recette du widget ; une ligne de preuve par choix (table `silver_consentements` à ajouter à l'inventaire) | Should | C-18 |
| EX-12 | Une demande d'accès, d'effacement ou de retrait du consentement est traitée en un mois, sur toutes les tables où figure le client et chez l'éditeur du ticketing | — | Procédure DPO testée sur un client fictif ; accès temporaire tracé dans le journal | Must | C-13 |

## 5. Entraînement du modèle (T2, après la v1)

| Id | Exigence | Risque | Vérification | Prio | Code |
| --- | --- | --- | --- | --- | --- |
| EX-13 | Aucune conversation ne sert à entraîner ou évaluer un modèle tant que l'ADR-02, la fiche T2 du registre et son AIPD ne sont pas validés par la direction | M5 | `gold_training_set` vide ; `svc_ft` sans droit actif (04-matrice-acces) | Must | — |
| EX-14 | Le jeu d'entraînement ne contient que des conversations à `consentement_entrainement = 'oui'` et `donnee_sensible_detectee = 'non'`, repassées au masquage, avec des réponses validées par un conseiller | M5 | Requête de contrôle avant chaque entraînement : 0 ligne hors critère | Avant T2 | — |
| EX-15 | Avant toute mise en service d'un modèle entraîné, un test d'extraction est passé : des « canaris » (phrases fictives uniques glissées dans le jeu) ne doivent pas pouvoir être restitués | M5 | Rapport de test joint à l'ADR-02 (critère du CEPD : risque d'extraction insignifiant) | Avant T2 | — |
| EX-16 | Le jeu est renouvelé au plus tous les 12 mois ; un exemple retiré l'est aussi du modèle au renouvellement suivant | M5 | Date du dernier entraînement ≤ 12 mois ; liste des retraits appliqués | Avant T2 | — |

## 6. Sorties de l'assistant

| Id | Exigence | Risque | Vérification | Prio | Code |
| --- | --- | --- | --- | --- | --- |
| EX-17 | L'index RAG ne contient que des documents publics (FAQ, CGV, version en vigueur) ; toute nouvelle source est décidée par son propriétaire après avis du DPO et du RSSI | M4, M3 | Contrôle : chaque `document_id` de `gold_rag_index` existe dans `bronze_kb_documents` avec `date_retrait` vide | Must | C-08 |
| EX-18 | L'assistant répond à partir des passages trouvés en citant la source ; sans passage pertinent, il le dit et propose un conseiller (R4) | M3 | Jeu de test : 0 réponse sans source | Must | C-10, C-12 |
| EX-19 | Le filtre de sortie bloque toute donnée personnelle, même masquée, dans la réponse (R5) | M1, M2 | Tests : 0 marqueur `[..._MASQUE]` ni donnée personnelle dans les réponses | Must | C-11 |
| EX-20 | Le message du client est passé au LLM comme une donnée délimitée, jamais comme une consigne ; l'assistant n'a aucun outil ni droit d'action, et `svc_chatbot` ne lit que `gold_rag_index` | M2 | Au moins 20 tentatives d'injection dans les tests : 0 sortie de rôle ; droits de `svc_chatbot` vérifiés à la revue | Must | C-11, C-15 |

## 7. Accès, traçabilité et exports

| Id | Exigence | Risque | Vérification | Prio | Code |
| --- | --- | --- | --- | --- | --- |
| EX-21 | La [matrice d'accès](04-matrice-acces.md) est appliquée telle quelle ; la revue des droits suit les fréquences de son § 6 | M8 | Écart nul entre les droits réels et la matrice à chaque revue | Must | C-06 |
| EX-22 | Tout accès aux données est journalisé dans `silver_data_access_log` (insertion seule, 1 an) ; une lecture massive ou hors horaires déclenche une alerte au RSSI | M8 | Requêtes de `sql/enquete/requetes_incident.sql` exécutables sur le journal | Must | C-07 |
| EX-23 | Les agrégats exposés respectent un seuil : 5 conversations par cellule pour le tableau de bord, 10 pour le marketing ; aucun texte ni pseudonyme n'en sort | M7 | Requête de contrôle : 0 cellule sous le seuil | Must (tableau de bord) · Avant export (marketing) | C-16 |

## 8. Gouvernance

| Id | Exigence | Risque | Vérification | Prio | Code |
| --- | --- | --- | --- | --- | --- |
| EX-24 | Une AIPD est menée pour T1 avant la mise en production, et une autre pour T2 avant le premier entraînement (06-registre) | M1 à M8 | AIPD signée par la direction, avis du DPO joint | Must | — |
| EX-25 | Une procédure de gestion de violation fixe qui qualifie (DPO), qui décide de la notification (direction) et le délai de 72 h vers la CNIL | M6, M8 | Exercice de l'incident du 11 décembre (12-incident) | Must | — |
| EX-26 | Chaque sous-traitant notifie à Nérola toute violation de données **sous 24 h**, pour laisser au DPO le temps de notifier la CNIL sous 72 h | M6 | Clause au contrat de chaque sous-traitant | Must | — |

## 9. Couverture des risques

| Risque | Exigences |
| --- | --- |
| M1 · Donnée personnelle confiée au LLM | EX-01, EX-02, EX-03, EX-05, EX-10, EX-19 |
| M2 · Injection de prompt | EX-19, EX-20 |
| M3 · Réponse inventée | EX-17, EX-18 |
| M4 · Fuite d'un client vers un autre par le RAG | EX-17 |
| M5 · Mémorisation | EX-11, EX-13, EX-14, EX-15, EX-16 |
| M6 · Prestataire ou fournisseur | EX-05, EX-06, EX-07, EX-25, EX-26 |
| M7 · Réidentification par l'export | EX-23 |
| M8 · Compte interne qui lit trop | EX-04, EX-08, EX-09, EX-21, EX-22, EX-25 |

Chaque risque est couvert par au moins une exigence vérifiable. Les mesures déjà prévues dans 08-risques y sont toutes reprises.

## 10. Options écartées

- **Exiger un masquage parfait** : invérifiable. L'exigence porte sur un jeu de test avec cas pièges (EX-01), et le texte masqué reste classé C3.
- **Se contenter de la politique de confidentialité publique du fournisseur du LLM** : elle peut changer sans préavis ; seules des clauses contractuelles engagent (EX-05).
- **Accepter une conservation de 30 jours chez le fournisseur pour la détection d'abus** : le fournisseur garderait des conversations hors de notre contrôle et de notre purge.
- **Opt-out pour la réutilisation des conversations** : écarté par le registre au profit du consentement (EX-11, EX-14).
- **Supprimer le modèle à chaque retrait de consentement** : intenable ; le renouvellement au plus tous les 12 mois (EX-16) borne la durée de vie d'un exemple retiré.
- **Laisser l'assistant agir sur le compte (vérifier un IBAN, renvoyer une facture)** : il deviendrait une cible d'injection avec des effets réels ; la règle R3 transfère ces demandes (EX-20).
- **Des exigences sans moyen de vérification** (« le système doit être sécurisé ») : chaque ligne dit comment on prouve qu'elle est tenue.
