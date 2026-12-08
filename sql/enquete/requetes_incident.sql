-- ---
-- audience: equipe
-- maturity: brouillon
-- maturity_note: "À revalider quand : journaux de l'incident reçus (11 décembre) et format de silver_data_access_log confirmé (C-07)"
-- owner: Kevin
-- ia: "amélioré avec l'aide de Claude"
-- ---
--
-- Requêtes types pour l'enquête sur incident (S3-04) : qui, quoi, quand, d'où.
--
-- Table interrogée : silver_data_access_log, colonnes reprises du TP Sorvenne
-- (02-inventaire.md) : "timestamp", "user", action, object, "rows", src.
-- Les heures sont en UTC (TIMESTAMPTZ) ; chaque requête affiche aussi l'heure de Paris.
-- "user" est un mot réservé en PostgreSQL : il doit rester entre guillemets.
--
-- Ce fichier est dans sql/enquete/ et non dans sql/ : docker-compose exécute les
-- fichiers sql/*.sql au premier démarrage de la base, pas les sous-dossiers.
--
-- Elles répondent aux questions de l'incident du 11 décembre (sujet, § 3.2) :
--   que s'est-il passé ?            requêtes 1 à 7 (repérer le compte et l'action anormale)
--   qui, quoi, quand, d'où ?        requête 8
--   depuis quand ?                  requête 9
--   quelles données sont touchées ? requête 10 (sert à décider s'il faut prévenir la CNIL)
--
-- Sous chaque titre : ce qu'un attaquant peut faire, et pourquoi c'est grave.
-- M1 à M8 renvoient aux scénarios de docs/livrables/08-risques.md.
--
-- Paramètres (psql) : à définir avant de lancer les requêtes 8 à 10.
--   \set compte 'nom_du_compte_suspect'

-- =====================================================================
-- 1. Vue d'ensemble : ce que fait chaque compte (requête du TP)
--    Une ligne détonne-t-elle ?
--    Attaquant : un compte volé ou un salarié lit des tables hors de sa mission, caché dans l'activité normale.
--    Problème : sans vue d'ensemble, l'abus passe inaperçu et l'action n'est rattachée à personne (M8, critère preuve).
-- =====================================================================
SELECT "user", action, object, COUNT(*) AS n, SUM("rows") AS lignes
FROM silver_data_access_log
GROUP BY "user", action, object
ORDER BY "user", n DESC;

-- =====================================================================
-- 2. Toutes les actions autres qu'une lecture (requête du TP)
--    INSERT, UPDATE, DELETE, COPY... : qui, quoi, quand, d'où
--    Attaquant : il modifie, supprime ou copie (COPY) des données hors de l'entrepôt, ou efface ses traces.
--    Problème : les données ne sont plus fiables ou ont quitté Nérola ; une ligne du journal supprimée casse la preuve (M8).
-- =====================================================================
SELECT "timestamp"                            AS heure_utc,
       "timestamp" AT TIME ZONE 'Europe/Paris' AS heure_paris,
       "user", action, object, "rows", src
FROM silver_data_access_log
WHERE action <> 'SELECT'
ORDER BY "timestamp";

-- =====================================================================
-- 3. Comptes de service qui sortent de la matrice (04-matrice-acces.md, 4.2)
--    Codes : R = SELECT, W = INSERT et UPDATE, I = INSERT, D = DELETE.
--    Toute ligne renvoyée est un écart à expliquer.
--    Attaquant : avec le secret volé d'un compte de service, il touche des tables que ce compte n'utilise jamais.
--    Problème : le secret a fuité ou les droits sont trop larges ; vérifie aussi que svc_chatbot ne lit que l'index RAG (M2, M8).
-- =====================================================================
WITH matrice (compte, objet, action) AS (
  VALUES
    -- svc_ingest : W sur le bronze
    ('svc_ingest', 'bronze_chat_messages',   'INSERT'), ('svc_ingest', 'bronze_chat_messages',   'UPDATE'),
    ('svc_ingest', 'bronze_support_emails',  'INSERT'), ('svc_ingest', 'bronze_support_emails',  'UPDATE'),
    ('svc_ingest', 'bronze_crm_clients',     'INSERT'), ('svc_ingest', 'bronze_crm_clients',     'UPDATE'),
    ('svc_ingest', 'bronze_kb_documents',    'INSERT'), ('svc_ingest', 'bronze_kb_documents',    'UPDATE'),
    -- svc_etl : R sur le bronze ; R, W sur silver et gold (sauf le journal)
    ('svc_etl', 'bronze_chat_messages',  'SELECT'),
    ('svc_etl', 'bronze_support_emails', 'SELECT'),
    ('svc_etl', 'bronze_crm_clients',    'SELECT'),
    ('svc_etl', 'bronze_kb_documents',   'SELECT'),
    ('svc_etl', 'silver_conversations',  'SELECT'), ('svc_etl', 'silver_conversations',  'INSERT'), ('svc_etl', 'silver_conversations',  'UPDATE'),
    ('svc_etl', 'silver_clients_pseudo', 'SELECT'), ('svc_etl', 'silver_clients_pseudo', 'INSERT'), ('svc_etl', 'silver_clients_pseudo', 'UPDATE'),
    ('svc_etl', 'silver_kb_chunks',      'SELECT'), ('svc_etl', 'silver_kb_chunks',      'INSERT'), ('svc_etl', 'silver_kb_chunks',      'UPDATE'),
    ('svc_etl', 'gold_rag_index',        'SELECT'), ('svc_etl', 'gold_rag_index',        'INSERT'), ('svc_etl', 'gold_rag_index',        'UPDATE'),
    ('svc_etl', 'gold_support_quality',  'SELECT'), ('svc_etl', 'gold_support_quality',  'INSERT'), ('svc_etl', 'gold_support_quality',  'UPDATE'),
    ('svc_etl', 'gold_training_set',     'SELECT'), ('svc_etl', 'gold_training_set',     'INSERT'), ('svc_etl', 'gold_training_set',     'UPDATE'),
    ('svc_etl', 'gold_marketing_export', 'SELECT'), ('svc_etl', 'gold_marketing_export', 'INSERT'), ('svc_etl', 'gold_marketing_export', 'UPDATE'),
    -- svc_chatbot, svc_dashboard, svc_ft : une seule table en lecture
    ('svc_chatbot',   'gold_rag_index',       'SELECT'),
    ('svc_dashboard', 'gold_support_quality', 'SELECT'),
    ('svc_ft',        'gold_training_set',    'SELECT'),
    -- svc_audit : insertion seule dans le journal
    ('svc_audit', 'silver_data_access_log', 'INSERT'),
    -- svc_purge : D sur les 12 tables
    ('svc_purge', 'bronze_chat_messages',   'DELETE'),
    ('svc_purge', 'bronze_support_emails',  'DELETE'),
    ('svc_purge', 'bronze_crm_clients',     'DELETE'),
    ('svc_purge', 'bronze_kb_documents',    'DELETE'),
    ('svc_purge', 'silver_conversations',   'DELETE'),
    ('svc_purge', 'silver_clients_pseudo',  'DELETE'),
    ('svc_purge', 'silver_kb_chunks',       'DELETE'),
    ('svc_purge', 'silver_data_access_log', 'DELETE'),
    ('svc_purge', 'gold_rag_index',         'DELETE'),
    ('svc_purge', 'gold_support_quality',   'DELETE'),
    ('svc_purge', 'gold_training_set',      'DELETE'),
    ('svc_purge', 'gold_marketing_export',  'DELETE')
)
SELECT l."timestamp"                            AS heure_utc,
       l."timestamp" AT TIME ZONE 'Europe/Paris' AS heure_paris,
       l."user", l.action, l.object, l."rows", l.src
FROM silver_data_access_log l
LEFT JOIN matrice m
       ON m.compte = l."user" AND m.objet = l.object AND m.action = l.action
WHERE l."user" LIKE 'svc\_%'
  AND m.compte IS NULL
ORDER BY l."timestamp";

-- =====================================================================
-- 4. Personnes qui lisent directement une table C3 ou le journal
--    Une personne ne lit les tables C3 que par une vue (v_...) ou par un accès
--    temporaire (T) : chaque ligne doit correspondre à une demande T validée.
--    Le journal n'est lu que par le DPO et le RSSI.
--    Attaquant : il lit en direct les conversations, le bronze ou la table qui permet de réidentifier, ou consulte le journal.
--    Problème : texte libre C3, santé possible (art. 9), avec ce que le masquage a laissé passer (M1, M8).
-- =====================================================================
SELECT "timestamp"                            AS heure_utc,
       "timestamp" AT TIME ZONE 'Europe/Paris' AS heure_paris,
       "user", action, object, "rows", src
FROM silver_data_access_log
WHERE "user" NOT LIKE 'svc\_%'
  AND object IN ('bronze_chat_messages', 'bronze_support_emails', 'bronze_crm_clients',
                 'silver_conversations', 'silver_clients_pseudo', 'gold_training_set',
                 'silver_data_access_log')
ORDER BY "timestamp";

-- =====================================================================
-- 5. Lectures massives : les 20 accès qui touchent le plus de lignes
--    Attaquant : il extrait d'un coup un grand nombre de conversations.
--    Problème : plus il y a de lignes, plus il y a de clients touchés ; ce volume sert à qualifier la violation (M8, S5-03).
-- =====================================================================
SELECT "timestamp"                            AS heure_utc,
       "timestamp" AT TIME ZONE 'Europe/Paris' AS heure_paris,
       "user", action, object, "rows", src
FROM silver_data_access_log
ORDER BY "rows" DESC NULLS LAST
LIMIT 20;

-- =====================================================================
-- 6. Accès hors horaires, à l'heure de Paris
--    Plage 8 h - 19 h du lundi au vendredi : à confirmer avec le service client.
--    Les comptes de service tournent la nuit (purge, 05-purge.md) : on ne regarde que les personnes.
--    Attaquant : il agit la nuit ou le week-end, quand personne ne surveille.
--    Problème : un accès à ces heures ne correspond à aucune mission métier (M8).
-- =====================================================================
SELECT "timestamp"                            AS heure_utc,
       "timestamp" AT TIME ZONE 'Europe/Paris' AS heure_paris,
       "user", action, object, "rows", src
FROM silver_data_access_log
WHERE "user" NOT LIKE 'svc\_%'
  AND (   EXTRACT(HOUR   FROM "timestamp" AT TIME ZONE 'Europe/Paris') NOT BETWEEN 8 AND 18
       OR EXTRACT(ISODOW FROM "timestamp" AT TIME ZONE 'Europe/Paris') IN (6, 7))
ORDER BY "timestamp";

-- =====================================================================
-- 7. Accès depuis une adresse hors du réseau interne
--    Dans le TP, 10.x = réseau interne : plage à confirmer pour Nérola.
--    Attaquant : il se connecte depuis l'extérieur avec des identifiants volés, ou c'est un tiers qui n'a rien à faire dans l'entrepôt.
--    Problème : la matrice ne donne aucun accès à l'entrepôt au prestataire (M6) ; une adresse externe signale un compte utilisé hors de Nérola.
-- =====================================================================
SELECT "timestamp"                            AS heure_utc,
       "timestamp" AT TIME ZONE 'Europe/Paris' AS heure_paris,
       "user", action, object, "rows", src
FROM silver_data_access_log
WHERE NOT (src << inet '10.0.0.0/8')
ORDER BY "timestamp";

-- =====================================================================
-- 8. Chronologie d'un compte suspect : qui, quoi, quand, d'où
--    Ce qu'elle montre : tout ce que le compte suspect a fait, dans l'ordre, avec l'heure de Paris.
--    Pourquoi : sans chronologie, impossible de rattacher les actions à leur auteur (preuve) ni d'écrire la note pour la direction (S5-02).
-- =====================================================================
SELECT "timestamp"                            AS heure_utc,
       "timestamp" AT TIME ZONE 'Europe/Paris' AS heure_paris,
       action, object, "rows", src
FROM silver_data_access_log
WHERE "user" = :'compte'
ORDER BY "timestamp";

-- =====================================================================
-- 9. Depuis quand : premier et dernier accès du compte, par table et par adresse
--    Ce qu'elle montre : depuis quand l'attaquant est présent, sur quelles tables et depuis quelles adresses.
--    Pourquoi : plus l'accès est ancien, plus il a pu récupérer de données ; s'il y a violation, la CNIL est notifiée sous 72 h (S5-03).
-- =====================================================================
SELECT object, src,
       MIN("timestamp") AS premier_acces_utc,
       MAX("timestamp") AS dernier_acces_utc,
       COUNT(*)         AS n,
       SUM("rows")      AS lignes
FROM silver_data_access_log
WHERE "user" = :'compte'
GROUP BY object, src
ORDER BY premier_acces_utc;

-- =====================================================================
-- 10. Quelles données sont touchées : lignes par table et niveau de l'inventaire
--     Ce qu'elle montre : ce que l'attaquant a réellement récupéré, table par table, avec le niveau C0 à C3 de l'inventaire.
--     Pourquoi : une table C3 peut contenir de la santé (art. 9) ; c'est ce qui décide de prévenir la CNIL et les clients (S5-03).
-- =====================================================================
WITH classification (objet, niveau) AS (
  VALUES
    ('bronze_chat_messages',   'C3'), ('bronze_support_emails', 'C3'),
    ('bronze_crm_clients',     'C3'), ('bronze_kb_documents',   'C0'),
    ('silver_conversations',   'C3'), ('silver_clients_pseudo', 'C3'),
    ('silver_kb_chunks',       'C0'), ('silver_data_access_log', 'C2'),
    ('gold_rag_index',         'C0'), ('gold_support_quality',  'C1'),
    ('gold_training_set',      'C3'), ('gold_marketing_export', 'C1')
)
SELECT l.object, COALESCE(c.niveau, 'vue ou objet hors inventaire') AS niveau,
       l.action, COUNT(*) AS n, SUM(l."rows") AS lignes
FROM silver_data_access_log l
LEFT JOIN classification c ON c.objet = l.object
WHERE l."user" = :'compte'
GROUP BY l.object, c.niveau, l.action
ORDER BY lignes DESC NULLS LAST;
