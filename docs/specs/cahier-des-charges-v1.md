---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : choix du LLM tranché (ADR-01) et règle de purge validée"
owner: à attribuer
ia: "Cahiers des charges fonctionnel et technique rédigés par Claude (Claude Code) à partir de sujets.md, plan-projet-6.md et du data stamp ; à relire et valider par le groupe"
---

# Cahiers des charges — Assistant IA service client (v1)

20 novembre 2026

## Contexte et périmètre v1

La v1 livre un assistant IA qui répond aux questions courantes des clients de Nérola Énergie, masque leurs données personnelles et passe la main à un conseiller quand il le faut. Elle ne réutilise aucune conversation pour entraîner un modèle.

Nérola Énergie est un fournisseur d'électricité fictif d'environ 400 000 clients. Le projet s'inscrit dans le projet 6 du cours « Souveraineté et sécurité de la donnée » (M2 Data Engineer, 2026-2027). Le jeu d'exemple `data/dataset_fictif_assistant_service_client.csv` compte 100 conversations fictives sur 3 canaux et 10 motifs.

| Dans la v1 | Reporté après la v1 |
| --- | --- |
| Réponses par RAG sur la FAQ et les CGV | Fine-tuning sur les conversations |
| Canaux site web et application | Canal courriel automatisé |
| Masquage des données personnelles avant tout stockage et tout appel au LLM | Rattachement au CRM (contrat, adresse, IBAN partiel) |
| Transfert vers un conseiller humain | Actions transactionnelles (modifier un IBAN, résilier) |
| Tableau de bord qualité du support | Export d'analyse pour le marketing |

## Cahier des charges fonctionnel

L'assistant doit résoudre seul la majorité des demandes simples, sans jamais exposer une donnée personnelle au modèle ni à un autre client.

### Utilisateurs

| Profil | Ce qu'il fait avec le système |
| --- | --- |
| Client | Pose une question sur le site ou l'application, note la réponse de 1 à 5 |
| Conseiller du service client | Reprend les conversations transférées, avec l'historique masqué |
| Responsable du service client | Suit la qualité dans le tableau de bord, met à jour la base de connaissances |
| DPO et RSSI | Contrôlent le masquage, la rétention et les accès |
| Équipe data | Exploite le pipeline et l'index RAG |

### Fonctionnalités v1

| Id | Fonctionnalité | Priorité |
| --- | --- | --- |
| F1 | Recevoir un message client depuis le widget du site ou de l'application | Must |
| F2 | Détecter et masquer les données personnelles (courriel, téléphone, IBAN, adresse, numéro de contrat) et sensibles (santé, précarité) avant tout traitement | Must |
| F3 | Classer le message dans l'un des 10 motifs (facture, paiement, déménagement, relevé de compteur, réclamation, contrat, espace client, souscription, résiliation, consommation) | Must |
| F4 | Répondre à partir de la FAQ et des CGV uniquement, en citant la source | Must |
| F5 | Transférer à un conseiller selon les règles R1 à R4 | Must |
| F6 | Recueillir la note de satisfaction de 1 à 5 en fin de conversation | Must |
| F7 | Informer le client qu'il parle à une IA et que ses données sont masquées | Must |
| F8 | Afficher un tableau de bord qualité : volume par canal et par motif, taux de transfert, satisfaction moyenne | Should |
| F9 | Recueillir le choix du client sur la réutilisation de sa conversation (oui, non, non recueilli), sans l'exploiter en v1 | Could |

### Règles métier

- **R1** : un motif « réclamation » ou « résiliation » part toujours chez un conseiller.
- **R2** : une donnée sensible détectée (santé, situation de précarité) déclenche un transfert prioritaire.
- **R3** : toute demande qui exige d'agir sur le compte (vérifier un IBAN, renvoyer une facture) part chez un conseiller.
- **R4** : si aucun document de la base ne répond à la question, l'assistant le dit et propose un conseiller au lieu d'inventer.
- **R5** : l'assistant ne répète jamais une donnée personnelle, même masquée, dans sa réponse.

### Hors périmètre v1

Fine-tuning, accès au CRM, actions sur le compte, canal courriel automatisé, export marketing.

### Critères de succès

| Indicateur | Cible v1 |
| --- | --- |
| Demandes résolues sans conseiller | ≥ 75 % (83 % dans le jeu d'exemple) |
| Satisfaction moyenne | ≥ 3,5 / 5 |
| Données personnelles transmises en clair au LLM | 0 sur le jeu de test |
| Réponses sans source dans la base | 0 sur le jeu de test |
| Temps de réponse | < 5 s pour 95 % des messages |

## Cahier des charges technique

Le message est masqué avant d'être stocké ou envoyé au LLM ; tout est hébergé dans l'UE, et le choix final du LLM relève de l'ADR-01 du 8 décembre.

```mermaid
flowchart LR
    client["Client<br/>site web, application"] --> masquage["Masquage<br/>Presidio + HMAC"]
    masquage --> classement["Classement<br/>motif, règles R1–R5"]
    classement --> rag["Recherche RAG<br/>FAQ, CGV (pgvector)"]
    rag --> llm["LLM hébergé UE<br/>sans rétention"]
    llm --> filtre["Filtre de sortie<br/>aucune donnée perso"]
    filtre -- réponse au client --> client
    classement -- transfert R1 à R4 --> conseiller["Conseiller humain<br/>historique masqué"]
    conseiller -- reprise --> client
    filtre -. conversation masquée .-> entrepot[("Entrepôt UE<br/>bronze (30 j) → silver (masqué, pseudonymisé) → gold (tableau de bord)")]

    style masquage stroke-width:3px
```

Le masquage est la seule porte d'entrée : le classement, le RAG, le LLM et l'entrepôt ne voient que des textes masqués.

### Composants et stack proposée

| Composant | Rôle | Choix v1 proposé |
| --- | --- | --- |
| Widget de chat | Saisie client, affichage de la réponse, note 1 à 5 | SaaS de ticketing (type Zendesk ou Intercom) ou widget maison |
| API d'orchestration | Reçoit le message, enchaîne masquage, classement, RAG, règles de transfert | Python + FastAPI, conteneurisée |
| Masquage | Détecte et remplace les données personnelles par des marqueurs (`[EMAIL_MASQUE]`, `[IBAN_MASQUE]`, `[DONNEE_SENSIBLE_MASQUEE]`) | Microsoft Presidio + modèle spaCy français + expressions régulières (IBAN, téléphone) |
| Pseudonymisation | Remplace l'identifiant client par un pseudonyme stable | HMAC-SHA256, clé dans un coffre (KMS) |
| Index RAG | Recherche des passages de FAQ et de CGV | PostgreSQL + pgvector, modèle d'embeddings hébergé en UE |
| LLM | Rédige la réponse à partir des passages trouvés | Option UE par API avec clause de non-rétention et de non-réutilisation, ou modèle auto-hébergé (à trancher dans l'ADR-01) |
| Entrepôt | Couches bronze, silver, gold | PostgreSQL managé chez un cloud UE |
| Tableau de bord | Indicateurs qualité (F8) | Metabase ou équivalent, branché sur la couche gold |

### Données

Le schéma de la table de conversations reprend les 13 colonnes du data stamp (`conversation_id`, `horodatage_utc`, `canal`, `motif`, `message_client`, `reponse_assistant`, `statut`, `transfert_humain`, `satisfaction_1_5`, trois indicateurs de données personnelles, `consentement_entrainement`). Les noms de tables et de colonnes restent identiques dans l'inventaire, la matrice d'accès et le schéma du pipeline.

| Couche | Contenu | Rétention proposée |
| --- | --- | --- |
| Bronze | Métadonnées brutes (horodatage, canal, IP), message déjà masqué | 30 jours |
| Silver | Conversations masquées, pseudonymisées, étiquetées (motif, statut, satisfaction) | À fixer dans la règle de purge |
| Gold | Index RAG (FAQ, CGV : aucune donnée client) ; agrégats du tableau de bord | Index : tant que le document est en vigueur ; agrégats : à fixer |

### Sécurité et conformité

- **Masquage en amont** : aucun texte client n'atteint le LLM, les journaux ou l'entrepôt avant le masquage.
- **Isolation du RAG** : l'index ne contient que des documents publics, donc aucune fuite d'un client vers un autre par la recherche.
- **Injection de prompt** : consigne système fixe, réponse limitée aux passages trouvés, filtre de sortie qui bloque toute donnée personnelle (R5).
- **Accès** : moindre privilège par rôle (matrice d'accès), comptes nominatifs, revue périodique des droits.
- **Traçabilité** : journal d'accès aux données (compte, action, table, nombre de lignes, IP source, horodatage UTC), base de l'enquête du 11 décembre.
- **Chiffrement** : TLS en transit, chiffrement au repos, clés dans le KMS du cloud UE.
- **Base légale** : exécution du contrat pour répondre au client ; aucune réutilisation pour l'entraînement en v1.

### Tests et recette

- Jeu de test : les 100 conversations fictives du CSV, enrichies de cas pièges (IBAN dans le texte, mention de santé, tentative d'injection).
- Contrôles automatiques : 0 donnée personnelle en clair après masquage, motif correct, règles R1 à R5 respectées, cohérence `statut` / `transfert_humain`.
- Aucune donnée réelle, à aucune étape.

## Questions ouvertes

- [ ] Quel LLM : API UE avec clause de non-rétention, ou modèle auto-hébergé ? (ADR-01, rôle A)
- [ ] Le masquage se fait-il dans le SaaS de ticketing ou seulement à l'entrée de notre API ? (rôle A)
- [ ] Quelles durées de rétention pour silver et gold ? (règle de purge, rôle B)
- [ ] Le fine-tuning sur conversations est-il abandonné ou seulement reporté, et sur quelle base légale ? (ADR-02, rôle B)
- [ ] Le canal courriel entre-t-il dans la v1, ou reste-t-il traité par les conseillers ?
