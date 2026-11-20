# 🔄 Pipeline de Données — Assistant IA Service Client

```mermaid
flowchart LR
    subgraph S1["1. SOURCES"]
        A[ Widget Chat / API LLM]
        B[ Outil Ticketing]
    end

    subgraph S2["2. RAW (Brut)"]
        C[( Stockage Objet Cloud<br/>Logs JSON bruts<br/>Rétention : 30j)]
    end

    subgraph S3["3. STAGING (Nettoyage)"]
        D[ Filtrage & Dédoublonnage]
        E[ Masquage PII & Hachage ID]
    end

    subgraph S4["4. CURATED (Prêt à l'emploi)"]
        F[( fact_conversations_kpis<br/>Sans texte)]
        G[( ai_training_pairs<br/>Textes anonymisés)]
    end

    subgraph S5["5. EXPOSITION"]
        H[ Dashboards BI<br/>Support & Produit]
        I[ Amélioration IA<br/>Éval / RAG / Fine-tuning]
    end

    A & B --> C --> D --> E
    E --> F --> H
    E --> G --> I

```
---

##  Détail étape par étape

### 1. Sources (Collecte)
* **Widget Chat / API LLM :** enregistre chaque message client (`user`), chaque réponse du bot (`assistant`), la version du modèle et la note de satisfaction (`pouce haut/bas`).
* **Outil Ticketing (Support) :** récupère le suivi lorsqu'une conversation est transférée à un humain (`escalated_to_human`), la catégorie du problème et le statut de résolution.

### 2. Zone RAW (Stockage Brut)
* **Stockage tel quel :** dépôt automatique des logs JSON bruts dans un bucket Cloud chiffré, sans modification.
* **Champs bruts reçus :** `conversation_id`, `timestamp`, `client_id`, `email`, `ip_address`, `sender`, `message_text`, `model_version`, `feedback_score`, `escalated_to_human`, `ticket_category`.
* **Rétention courte :** purge automatique au bout de **30 jours** (sert uniquement de filet de sécurité en cas d'erreur technique).

### 3. Zone STAGING (Nettoyage & Sécurisation)
* **Ce qu'on supprime (Filtrage) :**
  * Conversations vides, messages de test internes et erreurs système.
  * Champs techniques inutiles (`ip_address`, `user_agent`).
  * Conversations entières contenant des données critiques (numéro de carte bancaire, mot de passe, donnée de santé).
* **Ce qu'on normalise :**
  * Dédoublonnage des messages et conversion des dates en format standard (`UTC`).
  * Fusion des logs du **Chat** et des données du **Ticketing** via `conversation_id`.
* **Ce qu'on anonymise :**
  * Remplacement de `client_id` / `email` par un identifiant haché non réversible (`user_hash`).
  * Détection et masquage des données personnelles dans le texte (`[NOM]`, `[TEL]`, `[ADRESSE]`, `[CMD]`).

### 4. Zone CURATED (Données Prêtes à l'Emploi)
* **Séparation en 2 tables distinctes selon la finalité :**
  * **`fact_conversations_kpis` (Analytics) :** contient uniquement les métriques (`conversation_id`, `date`, `user_hash`, `ticket_category`, `model_version`, `nb_messages`, `escalated_to_human`, `feedback_score`) — **aucun texte conservé**.
  * **`ai_training_pairs` (Amélioration IA) :** contient les paires `question_masquee` / `reponse_masquee`, associées à `ticket_category`, `feedback_score` et `escalated_to_human` — **100 % sans PII**.

### 5. Exposition & Usages Métiers
* **Tableaux de bord BI (Support & Produit) :** alimentés par `fact_conversations_kpis` pour suivre le taux de résolution automatique, les pics de demandes et la satisfaction par version du modèle.
* **Boucle d'amélioration IA (Data Science / ML) :** alimentée par `ai_training_pairs` pour :
  * Évaluer les nouvelles versions du modèle sur des cas réels anonymisés.
  * Enrichir la base documentaire (**RAG**) sur les sujets où l'IA échoue souvent.
  * Ré-entraîner (**Fine-tuning**) l'assistant sur des réponses validées.



    