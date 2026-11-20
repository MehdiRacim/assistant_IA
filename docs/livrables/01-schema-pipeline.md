---
audience: equipe
maturity: brouillon
maturity_note: "À revalider quand : noms de tables confirmés dans l'inventaire (Mehdi) et la matrice d'accès (Kevin), et choix du LLM tranché (ADR-01)"
owner: Alex
ia: "Schéma Mermaid et description proposés par Claude (Claude Code) à partir de plan-projet-6.md et du cahier des charges v1 ; à relire et valider par Alex"
---

# Schéma du pipeline : assistant IA de service client

Tout texte client passe par le masquage avant d'entrer dans l'entrepôt ou d'atteindre le LLM. Le pipeline suit les couches bronze → silver → gold et alimente quatre sorties ; deux d'entre elles (jeu d'entraînement, export marketing) sont hors de la v1 mais restent dans le schéma, car le dossier doit en analyser les risques.

Source du schéma : [schema-pipeline.mmd](schema-pipeline.mmd). Les éléments en pointillés sont hors du périmètre v1 ; le masquage, encadré en gras, est le point de contrôle principal.

```mermaid
flowchart LR
    clients(["Clients"])

    subgraph SRC["Sources"]
        direction TB
        subgraph SAAS["SaaS de ticketing (éditeur tiers)"]
            widget["Widget de chat<br/>site web, application"]
            mails["E-mails du support"]
        end
        crm["CRM clients<br/>contrat, adresse, IBAN partiel"]
        kb["Base de connaissances<br/>FAQ, CGV"]
    end

    mask{{"Masquage à l'ingestion<br/>Presidio + regex, HMAC"}}

    subgraph CLOUD["Entrepôt : cloud UE"]
        direction LR
        subgraph BRONZE["Bronze : brut, 30 j"]
            direction TB
            b_chat[("bronze_chat_messages")]
            b_mail[("bronze_support_emails")]
            b_crm[("bronze_crm_clients")]
            b_kb[("bronze_kb_documents")]
        end
        subgraph SILVER["Silver : nettoyé, masqué, pseudonymisé"]
            direction TB
            s_conv[("silver_conversations")]
            s_cli[("silver_clients_pseudo")]
            s_kb[("silver_kb_chunks")]
            s_log[("silver_data_access_log")]
        end
        subgraph GOLD["Gold : prêt pour les métiers"]
            direction TB
            g_rag[("gold_rag_index")]
            g_qual[("gold_support_quality")]
            g_train[("gold_training_set")]
            g_mkt[("gold_marketing_export")]
        end
    end

    subgraph EXPO["Exposition"]
        direction TB
        bot["Chatbot<br/>API d'orchestration"]
        dash["Tableau de bord support"]
        ft["Fine-tuning"]
        export["Export marketing"]
    end

    llm["LLM : fournisseur selon l'ADR-01<br/>API UE sans rétention ou auto-hébergé"]

    subgraph USERS["Métiers"]
        direction TB
        sc(["Service client"])
        ml(["Équipe data / ML"])
        mkt(["Marketing"])
        dpo(["DPO, RSSI"])
    end

    clients --> widget
    widget --> mask
    mails --> mask
    mask --> b_chat
    mask --> b_mail
    crm --> b_crm
    kb --> b_kb

    b_chat --> s_conv
    b_mail --> s_conv
    b_crm --> s_cli
    s_cli -. "rattachement pseudonymisé" .-> s_conv
    b_kb --> s_kb

    s_kb --> g_rag
    s_conv --> g_qual
    s_conv -- "opt-out respecté" --> g_train
    s_conv --> g_mkt

    mask -- "message masqué" --> bot
    g_rag -- "passages FAQ, CGV" --> bot
    bot -- "prompt masqué" --> llm
    llm -- "texte généré" --> bot
    bot -- "réponse filtrée" --> widget
    bot -- "transfert" --> sc

    g_qual --> dash --> sc
    g_train --> ft --> ml
    g_mkt --> export --> mkt
    s_log --> dpo

    classDef horsv1 stroke-dasharray: 5 5,color:#888
    classDef cle stroke-width:3px
    class crm,b_crm,s_cli,g_train,g_mkt,ft,export horsv1
    class mask cle
```

## Tables

Ces noms doivent rester identiques dans l'inventaire (`02-inventaire.md`) et la matrice d'accès (`04-matrice-acces.md`).

| Couche | Table | Contenu | Données personnelles | v1 |
| --- | --- | --- | --- | --- |
| Bronze | `bronze_chat_messages` | Messages du widget déjà masqués, horodatage UTC, canal, IP, identifiant client pseudonymisé | Oui (IP, métadonnées, texte libre résiduel) | Oui |
| Bronze | `bronze_support_emails` | E-mails du support déjà masqués, métadonnées d'envoi | Oui | Oui |
| Bronze | `bronze_crm_clients` | Extrait CRM : contrat, adresse, IBAN partiel | Oui, directement identifiantes | Non |
| Bronze | `bronze_kb_documents` | FAQ et CGV telles que publiées | Non | Oui |
| Silver | `silver_conversations` | Conversations nettoyées, étiquetées ; les 13 colonnes du data stamp | Oui, pseudonymisées | Oui |
| Silver | `silver_clients_pseudo` | Table de correspondance pseudonyme ↔ contrat, sans identité en clair | Oui, pseudonymisées | Non |
| Silver | `silver_kb_chunks` | FAQ et CGV découpées en passages | Non | Oui |
| Silver | `silver_data_access_log` | Journal d'accès : compte, action, table, lignes, IP source, horodatage UTC | Oui (comptes des salariés) | Oui |
| Gold | `gold_rag_index` | Vecteurs des passages FAQ et CGV (pgvector) | Non | Oui |
| Gold | `gold_support_quality` | Agrégats : volume par canal et motif, taux de transfert, satisfaction | Non (agrégés) | Oui |
| Gold | `gold_training_set` | Conversations masquées des clients qui n'ont pas refusé la réutilisation | Risque résiduel de réidentification | Non |
| Gold | `gold_marketing_export` | Motifs et satisfaction agrégés pour le marketing | À limiter à des agrégats | Non |

## Flux et hébergement

| Zone | Composants | Hébergement |
| --- | --- | --- |
| SaaS de ticketing | Widget de chat, e-mails du support | Éditeur tiers (localisation à vérifier dans le contrat) |
| Entrepôt | Couches bronze, silver, gold, journal d'accès | Cloud UE, PostgreSQL managé + pgvector |
| Exposition | Chatbot (API d'orchestration), tableau de bord, fine-tuning, export marketing | Cloud UE |
| LLM | Rédaction de la réponse à partir des passages trouvés | API UE sans rétention ou modèle auto-hébergé (ADR-01) |

## Options écartées

- **Masquer en silver plutôt qu'à l'ingestion** : le texte brut resterait 30 jours en bronze, lisible par toute personne ayant accès à cette couche.
- **Envoyer au LLM le message brut** : le fournisseur recevrait IBAN, coordonnées et données de santé.
- **Indexer les conversations dans le RAG** : un client pourrait recevoir dans une réponse des éléments de la conversation d'un autre client.
- **Relier directement le CRM au chatbot** : reporté ; la v1 ne fait aucune action sur le compte.
