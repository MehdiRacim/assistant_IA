---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : ressource sur la sécurité des pipelines d'IA reçue (S1-05), puis analyse de risques allégée complète (S4-01, 8 décembre)"
owner: Kevin
ia: "Premières menaces amélioré avec l'aide de Claude."
cadre_legal:
  - "RGPD art. 9 : la santé peut apparaître dans le texte libre des clients"
  - "RGPD art. 25 et 32 : mesures appropriées aux risques, protection des données par défaut"
  - "RGPD art. 28 : sous-traitants (SaaS de ticketing, fournisseur du LLM, hébergeur) sous contrat"
  - "CEPD, avis 28/2024, § 43 : un modèle entraîné sur des données personnelles n'est anonyme que si le risque d'extraction est insignifiant"
---

# Premières menaces : scénarios IA

Brouillon de l'analyse de risques (S3-03), à compléter en S4-01. Il recense les menaces propres à un assistant IA sur le pipeline de Nérola Énergie, avec le vocabulaire de la séance 1. Il ne calcule pas encore de niveau de risque.


## 1. Vocabulaire utilisé (séance 1)

| Terme | Sens |
| --- | --- |
| Menace | Qui ou quoi peut nuire |
| Bien support | Ce sur quoi vit la donnée (base, service, fournisseur, personne) |
| Vulnérabilité | La faille d'un bien support |
| Événement redouté | Ce qu'on craint pour une valeur métier, sur un critère DICP (disponibilité, intégrité, confidentialité, preuve) |
| Impact | Ce qu'on perd : faible, modéré, élevé |
| Vraisemblance | La chance que ça arrive : rare, possible, probable |

Les niveaux donnés ici sont une **première estimation**, justifiée par la classification de l'[inventaire](02-inventaire.md) et le périmètre v1. Ils seront discutés en S4-01.

## 2. Synthèse

| # | Scénario | Critère DICP | Impact | Vraisemblance (v1) | Dans la v1 |
| --- | --- | --- | --- | --- | --- |
| M1 | Donnée personnelle qui passe malgré le masquage | C | Élevé | Possible | Oui |
| M2 | Injection de prompt | C, I | Modéré | Probable | Oui |
| M3 | Réponse inventée (hallucination) | I | Modéré | Possible | Oui |
| M4 | Fuite d'un client vers un autre par le RAG | C | Élevé | Rare | Oui (index) |
| M5 | Mémorisation par un modèle entraîné sur les conversations | C | Élevé | Sans objet en v1 | Non (ADR-02) |
| M6 | Accès d'un prestataire ou d'un fournisseur | C | Élevé | Possible | Oui |
| M7 | Réidentification par l'export marketing | C | Modéré | Rare | Non |
| M8 | Compte interne qui lit trop | C, P | Élevé | Possible | Oui |

## 3. Scénarios

### M1. Donnée personnelle qui passe malgré le masquage

- **Menace** : le client lui-même, qui écrit spontanément un IBAN, une adresse ou une information de santé (00-fiche-projet, § 7).
- **Bien support** : le module de masquage (Presidio, expressions régulières), les tables bronze et silver qui stockent le texte, et le LLM auto-hébergé (ADR-01).
- **Vulnérabilité** : un masquage automatique n'est jamais parfait : faute de frappe dans un IBAN, maladie citée sans mot-clé (02-inventaire, options écartées). La donnée non masquée est alors stockée et lisible par les rôles qui accèdent aux conversations.
- **Événement redouté** : une donnée de santé ou bancaire est conservée en clair dans l'entrepôt et lue par une personne qui n'avait pas à la voir (confidentialité).
- **Impact** : élevé (C3, art. 9 possible). Avec un LLM par API, elle partirait en plus chez un tiers et deviendrait difficile à effacer, comme pour Samsung en 2023 (séance 4) : c'est ce qui a motivé l'auto-hébergement (ADR-01).
- **Mesures déjà prévues** : masquage avant tout stockage et tout appel au LLM (cahier des charges) ; LLM auto-hébergé, sans accès à Internet : aucun prompt chez un tiers (ADR-01) ; texte C3 lu seulement par une vue ou un accès temporaire (04-matrice-acces) ; tests « 0 donnée personnelle en clair » sur le CSV et des cas pièges (C-14).

### M2. Injection de prompt

- **Menace** : un client malveillant qui écrit des instructions dans son message pour détourner l'assistant.
- **Bien support** : l'API d'orchestration et le LLM.
- **Vulnérabilité** : le LLM lit le message du client et ses propres consignes dans le même texte.
- **Événement redouté** : l'assistant sort de son rôle : il affirme une fausse règle au client (intégrité) ou révèle ce qu'il a reçu (confidentialité).
- **Impact** : modéré. `svc_chatbot` ne lit que `gold_rag_index`, soit la FAQ et les CGV, qui sont publiques (04-matrice-acces, 4.2) : une injection ne peut pas atteindre les conversations des autres clients. Le risque principal porte sur l'intégrité de la réponse.
- **Mesures déjà prévues** : consigne système fixe, réponse limitée aux passages trouvés, filtre de sortie (R5) (cahier des charges) ; tests d'injection (C-15).

### M3. Réponse inventée (hallucination)

- **Menace** : le modèle lui-même, sans intention de nuire.
- **Bien support** : le LLM.
- **Vulnérabilité** : un LLM produit un texte plausible même quand aucun document ne répond.
- **Événement redouté** : l'assistant promet au client un délai, un tarif ou un droit absent des CGV (intégrité).
- **Impact** : modéré : la réponse engage Nérola face au client (contestation).
- **Mesures déjà prévues** : réponse à partir de la FAQ et des CGV uniquement, en citant la source (F4) ; sans document, l'assistant le dit et propose un conseiller (R4) ; critère « 0 réponse sans source » sur le jeu de test ; l'index ne garde que la version en vigueur des CGV (05-purge).

### M4. Fuite d'un client vers un autre par le RAG

- **Menace** : une évolution du pipeline (ajout des conversations à l'index pour « améliorer les réponses »).
- **Bien support** : `gold_rag_index`.
- **Vulnérabilité** : aucune en v1 : l'index ne contient que la FAQ et les CGV (02-inventaire). Elle apparaîtrait si l'on y indexait des conversations.
- **Événement redouté** : un client reçoit dans sa réponse un extrait de la conversation d'un autre client (confidentialité).
- **Impact** : élevé (texte libre C3).
- **Mesures déjà prévues** : indexation des conversations écartée (01-schema-pipeline, options écartées) ; `gold_rag_index` classé C0 ; tout ajout de source au pipeline est décidé par le propriétaire de la table, après avis du DPO et du RSSI (03-roles, RACI).

### M5. Mémorisation par un modèle entraîné sur les conversations

- **Menace** : un utilisateur du modèle qui lui fait réciter des fragments de son entraînement, volontairement ou non.
- **Bien support** : `gold_training_set` et le modèle fine-tuné (hors v1).
- **Vulnérabilité** : un modèle de langage peut restituer mot pour mot des données de son entraînement : des chercheurs ont fait réciter à GPT-2 des noms, des numéros et des courriels (Carlini et al., 2021, séance 3).
- **Événement redouté** : le modèle restitue à un client une donnée d'un autre (confidentialité) ; une donnée retirée du jeu reste dans le modèle déjà entraîné (05-purge, limite connue).
- **Impact** : élevé. Pour le CEPD, le modèle ne serait pas anonyme si le risque d'extraction n'est pas insignifiant (avis 28/2024, § 43) : il relèverait alors du RGPD.
- **Vraisemblance** : sans objet en v1 (aucun entraînement). À évaluer dans l'ADR-02.
- **Mesures déjà prévues** : pas de fine-tuning en v1 ; conversations avec `donnee_sensible_detectee = 'oui'` exclues du jeu (02-inventaire) ; décision de la direction, avec sa propre base légale (03-roles).

### M6. Accès d'un prestataire ou d'un fournisseur

- **Menace** : l'éditeur du SaaS de ticketing, le fournisseur du LLM ou l'hébergeur ; ou une autorité étrangère qui les contraint (CLOUD Act, séance 4).
- **Bien support** : le SaaS de ticketing, qui reçoit le texte **avant** masquage (00-fiche-projet, § 5) ; l'entrepôt chez le cloud UE.
- **Vulnérabilité** : ces acteurs sont hors de notre matrice d'accès : celui qui tient l'infrastructure peut lire (séance 4).
- **Événement redouté** : lecture ou transmission des conversations en clair par un tiers (confidentialité).
- **Impact** : élevé (C3, art. 9 possible).
- **Mesures déjà prévues** : aucun accès du prestataire à l'entrepôt (04-matrice-acces) ; obligations de non-réutilisation, de non-rétention et de localisation fixées par contrat (03-roles) ; choix du fournisseur et de l'hébergement dans la note d'hébergement (S3-01) et l'ADR-01.

### M7. Réidentification par l'export marketing

- **Menace** : un destinataire de l'export qui recoupe les agrégats avec d'autres données.
- **Bien support** : `gold_marketing_export` (hors v1).
- **Vulnérabilité** : une cellule qui compte très peu de conversations renvoie à une personne (individualisation, corrélation, inférence : les trois risques vus en séance 3).
- **Événement redouté** : déduire le motif ou la satisfaction d'un client précis (confidentialité).
- **Impact** : modéré (agrégats C1, mais motif `paiement` lié à une possible précarité).
- **Mesures déjà prévues** : aucune cellule de moins de 10 conversations, aucun texte, aucun pseudonyme (02-inventaire) ; ouverture décidée par la direction du service client, propriétaire (03-roles).

### M8. Compte interne qui lit trop

- **Menace** : un salarié qui abuse de ses droits, ou un compte volé (« à personne par défaut, dedans aussi », séance 3).
- **Bien support** : l'entrepôt PostgreSQL et ses comptes.
- **Vulnérabilité** : un droit plus large que la mission, ou un accès temporaire qui n'expire pas.
- **Événement redouté** : lecture massive de conversations (confidentialité) ; action impossible à rattacher à son auteur (preuve).
- **Impact** : élevé (`silver_conversations` est C3).
- **Mesures déjà prévues** : matrice d'accès et revue des droits (04-matrice-acces) ; journal `silver_data_access_log` ; requêtes d'enquête (`sql/enquete/requetes_incident.sql`, S3-04).

## 4. Ce qui reste à faire en S4-01

- Confronter les scénarios à la ressource sur la sécurité des pipelines d'IA (S1-05).
- Valider les niveaux d'impact et de vraisemblance en groupe, puis en tirer les exigences (S4-02, Mehdi).
- Écrire les scénarios de test d'injection et de fuite qui alimentent C-15.

## 5. Options écartées

- **Ne retenir que les menaces externes** : un salarié, un prestataire ou le client lui-même peuvent nuire sans attaque (M1, M6, M8).
- **Calculer dès maintenant un niveau de risque chiffré** : la méthode complète vient plus tard dans le cours ; ce brouillon ne fait que décrire et estimer.
- **Traiter le fine-tuning comme hors sujet parce qu'il est hors v1** : c'est là que se jouent la base légale et la mémorisation (00-fiche-projet, § 2) ; le scénario reste dans l'analyse.
