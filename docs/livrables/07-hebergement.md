---
audience: equipe
maturity: final
maturity_note: "À revalider quand : disponibilité des GPU L4 dans la région retenue vérifiée, coûts confirmés sur la grille GCP, risque Cloud Act résiduel accepté par écrit (direction, avis du DPO), et décision formalisée dans l'ADR-01 (8 décembre)"
owner: Alex
ia: "Rédaction, comparatif et architecture proposés par Claude (Claude Code) à partir du schéma du pipeline, de l'inventaire, de la règle de purge, du cahier des charges v1 et des choix d'Alex (modèle Qwen 7B auto-hébergé, projet entièrement dockerisé, déploiement Terraform sur GCP en région UE) ; décisions prises par Alex"
---

# Note de choix d'hébergement : où tourne le LLM, sous l'angle de la souveraineté

Projet 6 · Nérola Énergie (fictive) · 7 décembre 2026

> **Décision.** Le LLM est un **modèle open-weights, Qwen2.5-7B-Instruct, auto-hébergé**. Aucun prompt ne part chez un fournisseur de modèle. Tout le pipeline tourne en **conteneurs Docker** sur **Google Cloud (GCP), dans une seule région de l'UE**, et l'infrastructure est décrite et déployée avec **Terraform**.
>
> GCP appartient à une société américaine : le **Cloud Act** s'applique, même si les données sont stockées en Europe. C'est le principal risque résiduel de ce choix. Il est réduit par des mesures techniques (section 5), accepté par écrit (section 8), et Docker et Terraform permettent de quitter GCP sans refaire le pipeline.

## 1. Deux décisions distinctes

| Question | Choix | Ce qu'il règle |
| --- | --- | --- |
| **Où tourne le modèle ?** | Auto-hébergé (option D), Qwen2.5-7B-Instruct | Aucun fournisseur de LLM ne reçoit de prompt : ni rétention, ni réutilisation pour l'entraînement, ni sous-traitant supplémentaire |
| **Chez quel hébergeur ?** | GCP, région UE unique, ressources contraintes à l'UE | L'emplacement des données et le chiffrement. Ne règle **pas** l'exposition aux lois américaines (section 8) |

## 2. Ce que reçoit chaque composant

Les niveaux viennent de l'[inventaire](02-inventaire.md). Avec l'auto-hébergement, tous les composants tournent chez le même hébergeur. Il n'y a plus de fournisseur de LLM ni de fournisseur d'embeddings.

| Composant | Ce qu'il reçoit | Niveau | Où |
| --- | --- | --- | --- |
| Widget de chat (maison) | Message **brut** du client | **C3** | Conteneur `api`, masquage avant tout stockage |
| API d'orchestration + masquage | Message brut en mémoire, puis masqué | **C3** | Conteneur `api` |
| Modèle d'embeddings | Passages FAQ/CGV ; message masqué au moment de la recherche | C0 à C3 résiduel | Conteneur `api` (CPU) |
| LLM Qwen 7B | Consigne système, passages FAQ/CGV, message **masqué** | C2 à C3 résiduel | Conteneur `llm` (GPU), sans accès à Internet |
| Base PostgreSQL + pgvector | Bronze, silver, gold, journal d'accès | **C3** | Conteneur `db`, disque chiffré |
| Clé HMAC | Clé de pseudonymisation | **C3** | Secret Manager, chiffré par une clé gérée par Nérola (CMEK) |
| Tableau de bord Metabase | Agrégats gold | C1 | Conteneur `metabase`, non exposé sur Internet |

Le masquage n'est jamais parfait : une mention de santé (art. 9) peut subsister dans le prompt. Avec l'auto-hébergement, ce résidu ne quitte plus notre infrastructure.

## 3. Le choix du modèle : pourquoi l'auto-hébergement, et pourquoi Qwen 7B

### 3.1 Les options pour le LLM

| | A. LLM américain par API | B. LLM européen par API | C. LLM qualifié SecNumCloud | **D. Open-weights auto-hébergé (retenu)** |
| --- | --- | --- | --- | --- |
| Prompt envoyé à un tiers | Oui | Oui | Oui | **Non** |
| Rétention des prompts | Souvent 30 jours (détection d'abus) | À négocier | À négocier | **Aucune hors de notre infra** |
| Réutilisation pour l'entraînement | À exclure par contrat | À exclure par contrat | À exclure par contrat | **Impossible** |
| Lois extraterritoriales sur le modèle | Exposé | Faible | Protégé | Celles de l'hébergeur (section 8) |
| Réversibilité | Moyenne | Moyenne | Faible | **Bonne** : poids et conteneur en main |
| Fine-tuning futur (ADR-02) | Données envoyées au fournisseur | Idem | Idem | **Sur place**, le jeu d'entraînement C3 ne sort pas |
| Effort d'exploitation | Très faible | Très faible | Moyen | Moyen : un GPU, un conteneur |

**D l'emporte** pour trois raisons. Aucun texte client, même masqué, ne part chez un fournisseur de modèle. Les questions contractuelles de rétention et de réutilisation disparaissent. Et le futur fine-tuning (ADR-02) pourra se faire sans sortir le jeu d'entraînement. L'effort d'exploitation, principal argument contre D, reste faible avec un modèle de 7 milliards de paramètres : un seul GPU suffit (section 4.3).

### 3.2 Pourquoi Qwen2.5-7B-Instruct

| Critère | Constat |
| --- | --- |
| Licence | Apache 2.0 : usage commercial, modification et fine-tuning autorisés |
| Taille | 7,6 milliards de paramètres, ~15 Go en bf16 : tient sur **un GPU NVIDIA L4 (24 Go)** |
| Qualité | Suffisante pour reformuler des passages de FAQ en français ; l'assistant ne raisonne pas sur des cas complexes |
| Contexte | 32 000 jetons : largement assez pour la consigne, 3 à 5 passages et le message |
| Service | Compatible avec **vLLM**, qui expose une API au format OpenAI : le client LLM (C-10) reste interchangeable |

**L'origine du modèle n'est pas un flux de données.** Qwen est publié par Alibaba Cloud (Chine), mais les poids tournent chez nous, sans connexion à l'éditeur. Les risques à traiter sont ceux de la **chaîne d'approvisionnement** :

- les poids sont téléchargés au format `safetensors`, qui ne contient pas de code exécutable ;
- la révision est figée et son empreinte SHA-256 vérifiée ;
- une copie est gardée dans notre bucket ;
- le conteneur `llm` n'a pas accès à Internet à l'exécution.

Un modèle de 7 milliards de paramètres résiste moins bien à l'**injection de prompt** qu'un grand modèle. Le filtre de sortie (R5, C-11) et la consigne système fixe sont donc indispensables. Ce point est à reprendre dans l'[analyse de risques](08-risques.md).

## 4. L'architecture cible

### 4.1 Schéma

```mermaid
flowchart LR
    client(["Client<br/>site, application"])
    staff(["Équipe data, support<br/>via IAP"])

    subgraph GCP["GCP : projet Nérola, région UE unique"]
        subgraph VPC["VPC privé"]
            subgraph APP["VM app : Docker Compose"]
                proxy["caddy<br/>TLS, seul port public 443"]
                api["api<br/>FastAPI, widget, masquage,<br/>embeddings CPU"]
                db[("db<br/>PostgreSQL + pgvector")]
                meta["metabase<br/>gold seulement"]
            end
            subgraph GPU["VM llm : GPU L4, sans IP publique"]
                vllm["llm<br/>vLLM + Qwen2.5-7B-Instruct"]
            end
        end
        sm["Secret Manager<br/>mot de passe base, clé HMAC"]
        kms["Cloud KMS<br/>clés CMEK de Nérola"]
        gcs[("Cloud Storage UE<br/>poids du modèle, état Terraform")]
        ar["Artifact Registry UE<br/>images Docker"]
        snap[("Instantanés de disques<br/>35 jours")]
        logs["Cloud Logging UE<br/>journaux d'audit, sans texte client"]
    end

    client -- HTTPS --> proxy --> api
    api -- "prompt masqué" --> vllm
    api --> db
    meta --> db
    staff -. "tunnel IAP" .-> meta
    sm --> api
    kms -. chiffre .-> sm
    kms -. chiffre .-> db
    kms -. chiffre .-> gcs
    gcs -- "poids figés" --> vllm
    ar --> APP
    ar --> GPU
    db -.-> snap

    style api stroke-width:3px
```

### 4.2 Les conteneurs

Le `docker-compose.yml` du dépôt est étendu : le même fichier sert en local et sur la VM, avec une surcharge par environnement.

| Conteneur | Image | Rôle | Exposition |
| --- | --- | --- | --- |
| `caddy` | Caddy, version figée | Reverse proxy, certificat TLS | Port 443 public, seul point d'entrée |
| `api` | Image du projet (`Dockerfile`) | Widget de chat, masquage Presidio + spaCy FR, pseudonymisation HMAC, embeddings, RAG, règles R1 à R5, filtre de sortie | Réseau Docker interne |
| `db` | `pgvector/pgvector`, version figée | Entrepôt bronze, silver, gold et index RAG | Réseau interne, aucun port publié |
| `metabase` | Metabase, version figée | Tableau de bord qualité, compte en lecture sur gold | Accessible seulement par tunnel IAP |
| `llm` | `vllm/vllm-openai`, version figée | Sert Qwen2.5-7B-Instruct, API au format OpenAI | VM `llm`, joignable depuis la VM `app` seulement |

Toutes les images sont référencées par empreinte (`@sha256:…`), poussées dans Artifact Registry et analysées par l'analyse de vulnérabilités d'Artifact Registry avant le déploiement.

### 4.3 Les ressources GCP, décrites en Terraform

| Ressource | Choix | Pourquoi |
| --- | --- | --- |
| Région | **Une seule région UE**, de préférence `europe-west9` (Paris). Si les GPU L4 n'y sont pas proposés, `europe-west1` (Belgique) ou `europe-west4` (Pays-Bas) | Données en France si possible, sinon dans l'UE ; une seule région évite les flux entre régions. Disponibilité à vérifier (`gcloud compute accelerator-types list`) |
| Contrainte d'organisation | `gcp.resourceLocations` = `in:eu-locations` | Terraform ou un humain ne peut pas créer une ressource hors de l'UE par erreur |
| VM `app` | `e2-standard-4` (4 vCPU, 16 Go), Container-Optimized OS ou Debian + Docker | Presidio, spaCy et les embeddings tiennent sur CPU |
| VM `llm` | `g2-standard-8` + 1 GPU L4, **sans IP publique** | 24 Go de VRAM pour un modèle d'environ 15 Go ; ~9 000 appels par jour, soit environ 0,1 requête par seconde en moyenne |
| Réseau | VPC dédié, pare-feu : 443 vers `app` uniquement ; `app` → `llm` sur le port de vLLM ; SSH seulement par IAP ; pas de Cloud NAT pour `llm` | Moindre exposition ; le modèle ne peut rien envoyer vers Internet |
| Disques | Disques persistants chiffrés par **CMEK** (Cloud KMS) ; instantanés planifiés, conservés **35 jours** | Conforme à la [règle de purge](05-purge.md) pour les sauvegardes |
| Secrets | Secret Manager, réplication limitée à la région, chiffrement CMEK | Ni mot de passe ni clé HMAC dans le code, l'image ou Terraform |
| Stockage | Bucket UE pour les poids du modèle ; bucket UE versionné pour l'**état Terraform** | L'état Terraform peut contenir des informations sensibles : accès restreint, chiffré |
| Comptes de service | Un par VM, droits minimaux (lecture de ses secrets, de ses images, écriture de ses journaux) | Reprend la [matrice d'accès](04-matrice-acces.md) |
| Journaux | Cloud Logging dans un bucket de journaux UE ; journaux d'audit d'accès aux données activés ; **aucun texte de message dans les journaux** | Traçabilité de l'administration ; durée de 30 jours pour les journaux applicatifs |

Terraform est la seule voie de modification de l'infrastructure : toute modification passe par une revue de code sur le dépôt, puis `terraform plan` et `terraform apply`. Les modifications manuelles dans la console sont interdites et détectées par le prochain `terraform plan`.

## 5. Les mesures de souveraineté sur GCP

| Mesure | Effet | Limite |
| --- | --- | --- |
| Région UE + contrainte `gcp.resourceLocations` | Les données sont stockées et traitées dans l'UE | Ne protège pas d'une injonction américaine adressée à Google |
| **LLM auto-hébergé, sans accès à Internet** | Aucun prompt ne part chez un fournisseur de modèle | — |
| **Masquage avant tout stockage** | La base et le LLM ne voient que du texte masqué | Résidu possible (art. 9) |
| **CMEK** (clés gérées par Nérola dans Cloud KMS) | Nérola peut révoquer ou détruire les clés, ce qui rend les données illisibles | Les clés restent chez Google |
| Option : **Cloud External Key Manager (EKM)** | Les clés restent chez un gestionnaire de clés externe européen ; Google ne peut pas déchiffrer sans lui | Coût et complexité : prévu après la v1 (section 8) |
| Access Transparency, Access Approval | Journalise et soumet à approbation les accès du personnel de Google | Dépend du niveau de support souscrit |
| Docker + Terraform | Réversibilité : les conteneurs tournent sur n'importe quel hébergeur ; seul le code Terraform propre à GCP est à réécrire | — |

## 6. Le coût estimé

Ce sont des ordres de grandeur, à **vérifier sur la grille de prix GCP** de la région retenue (prix à la demande, sans engagement).

| Poste | Hypothèse | Ordre de grandeur mensuel |
| --- | --- | --- |
| VM `llm` (`g2-standard-8` + L4) | 24 h/24 | ~600 à 800 € |
| VM `app` (`e2-standard-4`) | 24 h/24 | ~100 à 150 € |
| Disques, instantanés, stockage, journaux | ~200 Go | ~30 à 60 € |
| **Total** | | **~750 à 1 000 € par mois** |

Un engagement d'un an sur les VM réduit ce coût. Pour la démo du cours, les VM sont arrêtées en dehors des séances.

**La disponibilité en v1 repose sur un seul GPU.** Si le LLM ne répond pas, l'API applique la règle R4 : elle le dit au client et propose un conseiller. Une seconde VM `llm` est à ajouter si l'indisponibilité observée dépasse ce que le service client accepte.

## 7. Les conséquences sur le reste du dossier

| Pièce | Ce qui change |
| --- | --- |
| [01-schema-pipeline](01-schema-pipeline.md) | Le widget est maison (dans `api`), le LLM est « Qwen 7B auto-hébergé », l'entrepôt est sur « GCP, région UE » |
| [03-roles](03-roles.md) | Les sous-traitants deviennent Google Cloud (hébergeur) et, s'il est conservé, l'éditeur du ticketing ; il n'y a plus de fournisseur de LLM |
| [04-matrice-acces](04-matrice-acces.md) | Ajouter les comptes de service GCP (`sa-app`, `sa-llm`, `sa-terraform`) et les rôles IAM |
| [05-purge](05-purge.md) | La ligne « fournisseur du LLM » devient « aucun tiers, aucune journalisation des prompts » ; les instantanés de disques sont gardés 35 jours |
| [06-registre](06-registre.md) | Destinataire : Google Cloud comme sous-traitant ; transfert hors UE : non prévu, mais risque d'accès au titre du Cloud Act |
| `08-risques` | Injection de prompt sur un petit modèle ; chaîne d'approvisionnement du modèle et des images ; injonction Cloud Act ; panne du GPU unique |
| `10-adr-01` | Formalise cette décision |
| [Cahier des charges v1](../specs/cahier-des-charges-v1.md) | Ferme la question ouverte sur le LLM ; ajoute Terraform et GCP |
| [Backlog](../pilotage/backlog.md) | Ajouter les tâches Terraform, l'image vLLM et le déploiement GCP aux livrables techniques d'Alex |

## 8. Le risque résiduel accepté et les conditions de révision

**Risque accepté.** Google LLC peut recevoir une injonction des autorités américaines (Cloud Act, FISA section 702) portant sur des données hébergées dans l'UE. Les données exposées seraient :

- des conversations masquées et pseudonymisées (C3 résiduel) ;
- le journal d'accès (données des salariés).

Avec CMEK, Google détient l'accès technique aux clés. Ce risque est accepté pour la v1, pour quatre raisons :

- le texte est masqué avant stockage ;
- aucun prompt ne part chez un fournisseur de modèle ;
- les clés sont révocables par Nérola ;
- la migration vers un hébergeur européen est préparée par Docker et Terraform.

L'acceptation doit être signée par la direction (responsable de traitement), après avis du DPO, et consignée dans l'ADR-01.

**Conditions de révision**, qui déclenchent une migration ou un renforcement :

- **Fine-tuning sur les conversations** (ADR-02) : le jeu d'entraînement est C3 non agrégé. Passer à EKM, ou migrer vers un hébergeur européen, avant tout entraînement.
- **Masquage insuffisant** : des données personnelles en clair mesurées dans les prompts par les tests (C-14).
- **Remise en cause du cadre de transfert UE–États-Unis**, ou injonction connue visant l'hébergeur.
- **Obligation réglementaire nouvelle** (statut NIS2, client public) : étudier une offre qualifiée SecNumCloud ou un hébergeur européen. La migration porte sur le code Terraform ; les conteneurs restent identiques.

## 9. Options écartées

- **A. LLM américain par API** : le résidu non masqué partirait chez un fournisseur soumis au Cloud Act, avec une rétention possible des prompts.
- **B. LLM européen par API** : bonne option contractuelle, mais le prompt reste confié à un tiers et le fine-tuning futur exigerait d'envoyer le jeu d'entraînement.
- **C. LLM qualifié SecNumCloud** : disproportionné pour du texte masqué, offre rare et chère ; gardé comme cible si la réglementation l'exige.
- **Un modèle plus grand (70 milliards de paramètres)** : plusieurs GPU, coût multiplié, gain inutile pour reformuler des passages de FAQ.
- **Un hébergeur européen (non soumis au Cloud Act) plutôt que GCP** : meilleur sur la souveraineté. Le groupe retient GCP pour la maturité de son fournisseur Terraform, la disponibilité des GPU L4 en UE et ses services de sécurité (CMEK, EKM, IAP, contraintes d'organisation). Ce choix est gardé comme cible de migration (section 8).
- **Cloud SQL au lieu de PostgreSQL en conteneur** : sauvegardes gérées, mais moins portable et hors de l'exigence « entièrement dockerisé ».
- **GKE (Kubernetes)** : complexité d'exploitation injustifiée pour deux VM et cinq conteneurs.
- **Cloud Run avec GPU** : démarrage à froid de plusieurs minutes pour charger ~15 Go de poids, incompatible avec un temps de réponse inférieur à 5 s.
- **SaaS de ticketing américain pour le chat** : il recevrait le texte avant masquage ; remplacé par le widget maison.
- **Embeddings par l'API d'un fournisseur** : un sous-traitant de plus pour un petit modèle qui tourne sur CPU.

## 10. Questions ouvertes

- [ ] Région : les GPU L4 sont-ils proposés en `europe-west9` (Paris) ? Sinon, choisir `europe-west1` ou `europe-west4` (Alex)
- [ ] Coûts de la section 6 à vérifier sur la grille GCP (Alex)
- [ ] Ticketing pour les conseillers : en garder un pour les transferts (texte masqué seulement), ou une simple file dans l'API ? (groupe)
- [ ] Acceptation écrite du risque Cloud Act par la direction, avis du DPO (Mehdi)
- [ ] Statut NIS2 de Nérola selon la transposition française (Mehdi)
- [ ] Décision formalisée dans l'ADR-01 (Alex, 8 décembre)
