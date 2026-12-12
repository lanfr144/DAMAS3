-- ident "@(#)$Format:telemetrie:queries.sql:%an:%ae:%ad:%cn:%ce:%cd:%H:%D:%N$"
-- ============================================================================
-- DAMAS3 - Exercice TimescaleDB ("telemetrie")
-- Requêtes en SQL relationnel (PostgreSQL standard) vs SQL TimescaleDB
-- Spool file généré : queries_spool.txt (max 25 lignes par résultat)
-- Le spool contient aussi les instructions SQL exécutées (\set ECHO queries) et leur durée (Time:).
-- psql envoie l'écho sur la sortie standard : la sortie standard EST le spool, lancer avec
--   psql -h 127.0.0.1 -p 15432 -U telemetrie -d telemetrie -f queries.sql > queries_spool.txt
-- ou simplement : bash scripts/run-queries.sh
-- ============================================================================

\set ON_ERROR_STOP on

-- Paramètres des exercices 9 et 10 (modifiables ; utilisés sous la forme :'nom'::interval)
-- ex9_chunk_interval  : intervalle de chunk de l'état initial (TELEMETRIE_CHUNK_INTERVAL du .env)
-- ex10_chunk_interval : intervalle de chunk appliqué par l'exercice 10 ('7 days' = énoncé ; '1 day' = petits chunks)
\set ex9_chunk_interval '7 days'
\set ex10_chunk_interval '7 days'
\set QUIET on
\pset pager off
\timing on
\set ECHO queries
CREATE EXTENSION IF NOT EXISTS timescaledb_toolkit;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
==============================================================================
DAMAS3 - EXERCICE TIMESCALEDB : TABLE "telemetrie"
Comparaison : SQL relationnel (PostgreSQL standard) vs SQL TimescaleDB (+ Toolkit)
Exercices 1 à 10 (énoncé) + Exercices 11 à 15 (PDF "TimeSerie database -exo (1).pdf")
Chaque section affiche :
  - Les informations de l'exercice et la différence Relationnel vs TimescaleDB
  - La requête SQL exécutée
  - Le plan d'exécution et le temps d'exécution (EXPLAIN (ANALYZE, BUFFERS))
  - Le résultat limité à 25 lignes maximum (LIMIT 25)
==============================================================================

--- INFORMATIONS ENVIRONNEMENT ---$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

SELECT
    current_database()                                                        AS "database",
    current_setting('server_version')                                         AS "postgresql_version",
    (SELECT extversion FROM pg_extension WHERE extname = 'timescaledb')       AS "timescaledb_version",
    (SELECT extversion FROM pg_extension WHERE extname = 'timescaledb_toolkit') AS "toolkit_version",
    NOW()                                                                     AS "execution_timestamp",
    COUNT(*)                                                                  AS "total_rows",
    MIN("time")                                                               AS "min_time",
    MAX("time")                                                               AS "max_time"
FROM "telemetrie";


-- ============================================================================
-- EXERCICE 1 : Liste des Datasources
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 1 : Liste des Datasources
Différence Relationnel vs TimescaleDB :
  - Syntaxe identique (SELECT DISTINCT / GROUP BY).
  - En interne, TimescaleDB applique l'optimisation SkipScan sur l'index
    (datasource, time DESC) et sur les segments columnstore compressés.
==============================================================================

--- [1a] SQL relationnel & TimescaleDB : Liste distincte des datasources ---
QUERY:
  SELECT DISTINCT "datasource"
  FROM "telemetrie"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT DISTINCT "datasource"
FROM "telemetrie"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT DISTINCT "datasource"
FROM "telemetrie"
ORDER BY "datasource"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [1b] SQL relationnel & TimescaleDB : Datasources avec nombre de mesures ---
QUERY:
  SELECT
      "datasource",
      COUNT(*) AS "nb_mesures"
  FROM "telemetrie"
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    COUNT(*) AS "nb_mesures"
FROM "telemetrie"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    COUNT(*) AS "nb_mesures"
FROM "telemetrie"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;


-- ============================================================================
-- EXERCICE 2 : Dernière rentrée
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 2 : Dernière rentrée
Différence Relationnel vs TimescaleDB :
  - Globalement : MAX("time") est identique (optimisé par ChunkAppend).
  - Par capteur avec valeur associée : PostgreSQL utilise DISTINCT ON,
    tandis que TimescaleDB propose la fonction d'agrégation last(val, time).
==============================================================================

--- [2a] SQL relationnel & TimescaleDB : Dernière rentrée globale ---
QUERY:
  SELECT MAX("time") AS "derniere_rentree"
  FROM "telemetrie";

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT MAX("time") AS "derniere_rentree"
FROM "telemetrie";

\qecho RESULT (max 25 rows):
SELECT MAX("time") AS "derniere_rentree"
FROM "telemetrie";

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [2b] SQL relationnel : Dernière rentrée par capteur (DISTINCT ON) ---
QUERY:
  SELECT DISTINCT ON ("datasource")
      "datasource",
      "time"  AS "derniere_rentree",
      "value" AS "derniere_valeur",
      "state" AS "dernier_etat"
  FROM "telemetrie"
  ORDER BY "datasource", "time" DESC
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT DISTINCT ON ("datasource")
    "datasource",
    "time"  AS "derniere_rentree",
    "value" AS "derniere_valeur",
    "state" AS "dernier_etat"
FROM "telemetrie"
ORDER BY "datasource", "time" DESC
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT DISTINCT ON ("datasource")
    "datasource",
    "time"  AS "derniere_rentree",
    "value" AS "derniere_valeur",
    "state" AS "dernier_etat"
FROM "telemetrie"
ORDER BY "datasource", "time" DESC
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [2c] SQL TimescaleDB : Dernière rentrée par capteur (last()) ---
QUERY:
  SELECT
      "datasource",
      MAX("time")           AS "derniere_rentree",
      last("value", "time") AS "derniere_valeur",
      last("state", "time") AS "dernier_etat"
  FROM "telemetrie"
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    MAX("time")           AS "derniere_rentree",
    last("value", "time") AS "derniere_valeur",
    last("state", "time") AS "dernier_etat"
FROM "telemetrie"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    MAX("time")           AS "derniere_rentree",
    last("value", "time") AS "derniere_valeur",
    last("state", "time") AS "dernier_etat"
FROM "telemetrie"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;


-- ============================================================================
-- EXERCICE 3 : Moyenne par jour pour tous les capteurs
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 3 : Moyenne par jour pour tous les capteurs
Différence Relationnel vs TimescaleDB :
  - PostgreSQL utilise date_trunc('day', "time").
  - TimescaleDB utilise time_bucket('1 day', "time", 'Europe/Luxembourg')
    (intervalles arbitraires, fuseau explicite, Continuous Aggregates).
==============================================================================

--- [3a] SQL relationnel : Moyenne des valeurs par jour et par capteur (date_trunc) ---
QUERY:
  SELECT
      date_trunc('day', "time")       AS "jour",
      "datasource",
      ROUND(AVG("value")::numeric, 2) AS "moyenne_valeur",
      COUNT(*)                        AS "nb_mesures"
  FROM "telemetrie"
  GROUP BY date_trunc('day', "time"), "datasource"
  ORDER BY "jour" DESC, "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    date_trunc('day', "time")       AS "jour",
    "datasource",
    ROUND(AVG("value")::numeric, 2) AS "moyenne_valeur",
    COUNT(*)                        AS "nb_mesures"
FROM "telemetrie"
GROUP BY date_trunc('day', "time"), "datasource"
ORDER BY "jour" DESC, "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    date_trunc('day', "time")       AS "jour",
    "datasource",
    ROUND(AVG("value")::numeric, 2) AS "moyenne_valeur",
    COUNT(*)                        AS "nb_mesures"
FROM "telemetrie"
GROUP BY date_trunc('day', "time"), "datasource"
ORDER BY "jour" DESC, "datasource"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [3b] SQL TimescaleDB : Moyenne des valeurs par jour et par capteur (time_bucket) ---
QUERY:
  SELECT
      time_bucket('1 day', "time", 'Europe/Luxembourg') AS "jour",
      "datasource",
      ROUND(AVG("value")::numeric, 2)                   AS "moyenne_valeur",
      COUNT(*)                                          AS "nb_mesures"
  FROM "telemetrie"
  GROUP BY "jour", "datasource"
  ORDER BY "jour" DESC, "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    time_bucket('1 day', "time", 'Europe/Luxembourg') AS "jour",
    "datasource",
    ROUND(AVG("value")::numeric, 2)                   AS "moyenne_valeur",
    COUNT(*)                                          AS "nb_mesures"
FROM "telemetrie"
GROUP BY "jour", "datasource"
ORDER BY "jour" DESC, "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    time_bucket('1 day', "time", 'Europe/Luxembourg') AS "jour",
    "datasource",
    ROUND(AVG("value")::numeric, 2)                   AS "moyenne_valeur",
    COUNT(*)                                          AS "nb_mesures"
FROM "telemetrie"
GROUP BY "jour", "datasource"
ORDER BY "jour" DESC, "datasource"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [3c] SQL relationnel : Moyenne du nombre de relevés par jour et par capteur ---
QUERY:
  SELECT
      "datasource",
      CEIL(AVG("nb")) AS "moyenne_nb_mesures_par_jour"
  FROM (
      SELECT
          "datasource",
          date_trunc('day', "time") AS "jour",
          COUNT(*)                  AS "nb"
      FROM "telemetrie"
      GROUP BY "datasource", date_trunc('day', "time")
  ) AS "par_jour"
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    CEIL(AVG("nb")) AS "moyenne_nb_mesures_par_jour"
FROM (
    SELECT
        "datasource",
        date_trunc('day', "time") AS "jour",
        COUNT(*)                  AS "nb"
    FROM "telemetrie"
    GROUP BY "datasource", date_trunc('day', "time")
) AS "par_jour"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    CEIL(AVG("nb")) AS "moyenne_nb_mesures_par_jour"
FROM (
    SELECT
        "datasource",
        date_trunc('day', "time") AS "jour",
        COUNT(*)                  AS "nb"
    FROM "telemetrie"
    GROUP BY "datasource", date_trunc('day', "time")
) AS "par_jour"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [3d] SQL TimescaleDB : Moyenne du nombre de relevés par jour et par capteur (time_bucket) ---
QUERY:
  SELECT
      "datasource",
      CEIL(AVG("nb")) AS "moyenne_nb_mesures_par_jour"
  FROM (
      SELECT
          "datasource",
          time_bucket('1 day', "time", 'Europe/Luxembourg') AS "jour",
          COUNT(*)                                          AS "nb"
      FROM "telemetrie"
      GROUP BY "datasource", "jour"
  ) AS "par_jour"
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    CEIL(AVG("nb")) AS "moyenne_nb_mesures_par_jour"
FROM (
    SELECT
        "datasource",
        time_bucket('1 day', "time", 'Europe/Luxembourg') AS "jour",
        COUNT(*)                                          AS "nb"
    FROM "telemetrie"
    GROUP BY "datasource", "jour"
) AS "par_jour"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    CEIL(AVG("nb")) AS "moyenne_nb_mesures_par_jour"
FROM (
    SELECT
        "datasource",
        time_bucket('1 day', "time", 'Europe/Luxembourg') AS "jour",
        COUNT(*)                                          AS "nb"
    FROM "telemetrie"
    GROUP BY "datasource", "jour"
) AS "par_jour"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;


-- ============================================================================
-- EXERCICE 4 : Trous dans les mesures (> 5 min sans donnée)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 4 : Trous dans les mesures (> 5 min sans donnée)
Différence Relationnel vs TimescaleDB :
  - Écarts exacts entre mesures consécutives : LAG() (identique dans les deux).
  - Grille régulière de tranches vides : time_bucket_gapfill() (TimescaleDB,
    dans un CTE MATERIALIZED pour filtrer après le noeud GapFill).
==============================================================================

--- [4a] SQL relationnel & TimescaleDB : Détection exacte des trous > 5 min (LAG) ---
QUERY:
  WITH "intervals" AS (
      SELECT
          "datasource",
          LAG("time") OVER (PARTITION BY "datasource" ORDER BY "time")          AS "debut_trou",
          "time"                                                                AS "fin_trou",
          "time" - LAG("time") OVER (PARTITION BY "datasource" ORDER BY "time") AS "duree_trou"
      FROM "telemetrie"
  )
  SELECT "datasource", "debut_trou", "fin_trou", "duree_trou"
  FROM "intervals"
  WHERE "duree_trou" > INTERVAL '5 minutes'
  ORDER BY "duree_trou" DESC, "datasource", "debut_trou"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
WITH "intervals" AS (
    SELECT
        "datasource",
        LAG("time") OVER (PARTITION BY "datasource" ORDER BY "time")          AS "debut_trou",
        "time"                                                                AS "fin_trou",
        "time" - LAG("time") OVER (PARTITION BY "datasource" ORDER BY "time") AS "duree_trou"
    FROM "telemetrie"
)
SELECT
    "datasource",
    "debut_trou",
    "fin_trou",
    "duree_trou"
FROM "intervals"
WHERE "duree_trou" > INTERVAL '5 minutes'
ORDER BY "duree_trou" DESC, "datasource", "debut_trou"
LIMIT 25;

\qecho RESULT (max 25 rows):
WITH "intervals" AS (
    SELECT
        "datasource",
        LAG("time") OVER (PARTITION BY "datasource" ORDER BY "time")          AS "debut_trou",
        "time"                                                                AS "fin_trou",
        "time" - LAG("time") OVER (PARTITION BY "datasource" ORDER BY "time") AS "duree_trou"
    FROM "telemetrie"
)
SELECT
    "datasource",
    "debut_trou",
    "fin_trou",
    "duree_trou"
FROM "intervals"
WHERE "duree_trou" > INTERVAL '5 minutes'
ORDER BY "duree_trou" DESC, "datasource", "debut_trou"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [4b] SQL TimescaleDB : Tranches de 5 min vides via time_bucket_gapfill (cpu_percent) ---
QUERY:
  WITH "grille_5min" AS MATERIALIZED (
      SELECT
          "datasource",
          time_bucket_gapfill('5 minutes', "time") AS "bucket",
          COUNT("value")                           AS "nb_mesures"
      FROM "telemetrie"
      WHERE "datasource" = 'cpu_percent'
        AND "time" >= TIMESTAMPTZ '2026-02-25 09:00:00+01'
        AND "time" <  TIMESTAMPTZ '2026-11-06 14:45:00+01'
      GROUP BY "datasource", "bucket"
  )
  SELECT "datasource", "bucket" AS "tranche_5min_vide"
  FROM "grille_5min"
  WHERE "nb_mesures" IS NULL
  ORDER BY "bucket"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
WITH "grille_5min" AS MATERIALIZED (
    SELECT
        "datasource",
        time_bucket_gapfill('5 minutes', "time") AS "bucket",
        COUNT("value")                           AS "nb_mesures"
    FROM "telemetrie"
    WHERE "datasource" = 'cpu_percent'
      AND "time" >= TIMESTAMPTZ '2026-02-25 09:00:00+01'
      AND "time" <  TIMESTAMPTZ '2026-11-06 14:45:00+01'
    GROUP BY "datasource", "bucket"
)
SELECT
    "datasource",
    "bucket" AS "tranche_5min_vide"
FROM "grille_5min"
WHERE "nb_mesures" IS NULL
ORDER BY "bucket"
LIMIT 25;

\qecho RESULT (max 25 rows):
WITH "grille_5min" AS MATERIALIZED (
    SELECT
        "datasource",
        time_bucket_gapfill('5 minutes', "time") AS "bucket",
        COUNT("value")                           AS "nb_mesures"
    FROM "telemetrie"
    WHERE "datasource" = 'cpu_percent'
      AND "time" >= TIMESTAMPTZ '2026-02-25 09:00:00+01'
      AND "time" <  TIMESTAMPTZ '2026-11-06 14:45:00+01'
    GROUP BY "datasource", "bucket"
)
SELECT
    "datasource",
    "bucket" AS "tranche_5min_vide"
FROM "grille_5min"
WHERE "nb_mesures" IS NULL
ORDER BY "bucket"
LIMIT 25;


-- ============================================================================
-- EXERCICE 5 : États différents de 0 ou null
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 5 : États différents de 0 ou null
Différence Relationnel vs TimescaleDB :
  - Aucune différence syntaxique : WHERE "state" IS DISTINCT FROM '0'
    équivaut à ("state" <> '0' OR "state" IS NULL).
  - Note : pour exclure à la fois '0' et NULL :
    WHERE "state" IS NOT NULL AND "state" <> '0'.
==============================================================================

--- [5a] SQL relationnel & TimescaleDB : Détail des états anormaux ---
QUERY:
  SELECT "time", "datasource", "device", "value", "state"
  FROM "telemetrie"
  WHERE "state" IS DISTINCT FROM '0'
  ORDER BY "time" DESC
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "time",
    "datasource",
    "device",
    "value",
    "state"
FROM "telemetrie"
WHERE "state" IS DISTINCT FROM '0'
ORDER BY "time" DESC
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "time",
    "datasource",
    "device",
    "value",
    "state"
FROM "telemetrie"
WHERE "state" IS DISTINCT FROM '0'
ORDER BY "time" DESC
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [5b] SQL relationnel & TimescaleDB : Synthèse par état anormal ---
QUERY:
  SELECT "state", COUNT(*) AS "nb_lignes"
  FROM "telemetrie"
  WHERE "state" IS DISTINCT FROM '0'
  GROUP BY "state"
  ORDER BY "nb_lignes" DESC
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "state",
    COUNT(*) AS "nb_lignes"
FROM "telemetrie"
WHERE "state" IS DISTINCT FROM '0'
GROUP BY "state"
ORDER BY "nb_lignes" DESC
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "state",
    COUNT(*) AS "nb_lignes"
FROM "telemetrie"
WHERE "state" IS DISTINCT FROM '0'
GROUP BY "state"
ORDER BY "nb_lignes" DESC
LIMIT 25;


-- ============================================================================
-- EXERCICE 6 : Moyenne / min / max par heure pour un capteur (cpu_percent)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 6 : Moyenne / min / max par heure pour un capteur (cpu_percent)
Différence Relationnel vs TimescaleDB :
  - PostgreSQL : date_trunc('hour', "time").
  - TimescaleDB : time_bucket('1 hour', "time", 'Europe/Luxembourg').
==============================================================================

--- [6a] SQL relationnel : Agrégation horaire (date_trunc) ---
QUERY:
  SELECT
      date_trunc('hour', "time")      AS "heure",
      "datasource",
      ROUND(AVG("value")::numeric, 2) AS "moyenne",
      MIN("value")                    AS "minimum",
      MAX("value")                    AS "maximum",
      COUNT(*)                        AS "nb_mesures"
  FROM "telemetrie"
  WHERE "datasource" = 'cpu_percent'
  GROUP BY date_trunc('hour', "time"), "datasource"
  ORDER BY "heure" DESC
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    date_trunc('hour', "time")      AS "heure",
    "datasource",
    ROUND(AVG("value")::numeric, 2) AS "moyenne",
    MIN("value")                    AS "minimum",
    MAX("value")                    AS "maximum",
    COUNT(*)                        AS "nb_mesures"
FROM "telemetrie"
WHERE "datasource" = 'cpu_percent'
GROUP BY date_trunc('hour', "time"), "datasource"
ORDER BY "heure" DESC
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    date_trunc('hour', "time")      AS "heure",
    "datasource",
    ROUND(AVG("value")::numeric, 2) AS "moyenne",
    MIN("value")                    AS "minimum",
    MAX("value")                    AS "maximum",
    COUNT(*)                        AS "nb_mesures"
FROM "telemetrie"
WHERE "datasource" = 'cpu_percent'
GROUP BY date_trunc('hour', "time"), "datasource"
ORDER BY "heure" DESC
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [6b] SQL TimescaleDB : Agrégation horaire (time_bucket) ---
QUERY:
  SELECT
      time_bucket('1 hour', "time", 'Europe/Luxembourg') AS "heure",
      "datasource",
      ROUND(AVG("value")::numeric, 2)                    AS "moyenne",
      MIN("value")                                       AS "minimum",
      MAX("value")                                       AS "maximum",
      COUNT(*)                                           AS "nb_mesures"
  FROM "telemetrie"
  WHERE "datasource" = 'cpu_percent'
  GROUP BY "heure", "datasource"
  ORDER BY "heure" DESC
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    time_bucket('1 hour', "time", 'Europe/Luxembourg') AS "heure",
    "datasource",
    ROUND(AVG("value")::numeric, 2)                    AS "moyenne",
    MIN("value")                                       AS "minimum",
    MAX("value")                                       AS "maximum",
    COUNT(*)                                           AS "nb_mesures"
FROM "telemetrie"
WHERE "datasource" = 'cpu_percent'
GROUP BY "heure", "datasource"
ORDER BY "heure" DESC
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    time_bucket('1 hour', "time", 'Europe/Luxembourg') AS "heure",
    "datasource",
    ROUND(AVG("value")::numeric, 2)                    AS "moyenne",
    MIN("value")                                       AS "minimum",
    MAX("value")                                       AS "maximum",
    COUNT(*)                                           AS "nb_mesures"
FROM "telemetrie"
WHERE "datasource" = 'cpu_percent'
GROUP BY "heure", "datasource"
ORDER BY "heure" DESC
LIMIT 25;


-- ============================================================================
-- EXERCICE 7 : Nombre de partitions (chunks)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 7 : Nombre de partitions (chunks)
Différence Relationnel vs TimescaleDB :
  - PostgreSQL : catalogue système pg_inherits.
  - TimescaleDB : vue timescaledb_information.chunks ou fonction show_chunks().
==============================================================================

--- [7a] SQL relationnel : Comptage via pg_inherits ---
QUERY:
  SELECT COUNT(*) AS "nb_partitions"
  FROM pg_inherits
  WHERE inhparent = 'public.telemetrie'::regclass;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) AS "nb_partitions"
FROM pg_inherits
WHERE inhparent = 'public.telemetrie'::regclass;

\qecho RESULT (max 25 rows):
SELECT COUNT(*) AS "nb_partitions"
FROM pg_inherits
WHERE inhparent = 'public.telemetrie'::regclass;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [7b] SQL TimescaleDB : Comptage via timescaledb_information.chunks ---
QUERY:
  SELECT COUNT(*) AS "nb_chunks"
  FROM timescaledb_information.chunks
  WHERE hypertable_name = 'telemetrie';

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) AS "nb_chunks"
FROM timescaledb_information.chunks
WHERE hypertable_name = 'telemetrie';

\qecho RESULT (max 25 rows):
SELECT COUNT(*) AS "nb_chunks"
FROM timescaledb_information.chunks
WHERE hypertable_name = 'telemetrie';

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [7c] SQL TimescaleDB : Comptage via show_chunks() ---
QUERY:
  SELECT COUNT(*) AS "nb_chunks"
  FROM show_chunks('telemetrie');

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) AS "nb_chunks"
FROM show_chunks('telemetrie');

\qecho RESULT (max 25 rows):
SELECT COUNT(*) AS "nb_chunks"
FROM show_chunks('telemetrie');


-- ============================================================================
-- EXERCICE 8 : Nombre de partitions entre 2 dates (2026-03-01 -> 2026-06-01)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 8 : Nombre de partitions entre 2 dates (2026-03-01 -> 2026-06-01)
Différence Relationnel vs TimescaleDB :
  - PostgreSQL : parsing regex des contraintes CHECK dans pg_constraint.
  - TimescaleDB : range_start/range_end dans timescaledb_information.chunks
    (chevauchement) et show_chunks(newer_than, older_than) (inclusion stricte).
==============================================================================

--- [8a] SQL relationnel : Parsing des contraintes CHECK (pg_inherits + pg_constraint) ---
QUERY:
  WITH "partitions" AS (
      SELECT
          c.relname AS "partition_name",
          (regexp_match(pg_get_constraintdef(con.oid), '>= ''([^'']+)'''))[1]::timestamptz AS "range_start",
          (regexp_match(pg_get_constraintdef(con.oid), '< ''([^'']+)'''))[1]::timestamptz  AS "range_end"
      FROM pg_inherits i
      JOIN pg_class c        ON c.oid = i.inhrelid
      JOIN pg_constraint con ON con.conrelid = c.oid
      WHERE i.inhparent = 'public.telemetrie'::regclass
        AND con.contype = 'c'
  )
  SELECT
      COUNT(*) FILTER (WHERE "range_end" > TIMESTAMPTZ '2026-03-01 00:00:00+01' AND "range_start" < TIMESTAMPTZ '2026-06-01 00:00:00+02') AS "nb_partitions_chevauchement",
      COUNT(*) FILTER (WHERE "range_start" >= TIMESTAMPTZ '2026-03-01 00:00:00+01' AND "range_end" <= TIMESTAMPTZ '2026-06-01 00:00:00+02') AS "nb_partitions_incluses"
  FROM "partitions";

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
WITH "partitions" AS (
    SELECT
        c.relname AS "partition_name",
        (regexp_match(pg_get_constraintdef(con.oid), '>= ''([^'']+)'''))[1]::timestamptz AS "range_start",
        (regexp_match(pg_get_constraintdef(con.oid), '< ''([^'']+)'''))[1]::timestamptz  AS "range_end"
    FROM pg_inherits i
    JOIN pg_class c        ON c.oid = i.inhrelid
    JOIN pg_constraint con ON con.conrelid = c.oid
    WHERE i.inhparent = 'public.telemetrie'::regclass
      AND con.contype = 'c'
)
SELECT
    COUNT(*) FILTER (
        WHERE "range_end"   > TIMESTAMPTZ '2026-03-01 00:00:00+01'
          AND "range_start" < TIMESTAMPTZ '2026-06-01 00:00:00+02'
    ) AS "nb_partitions_chevauchement",
    COUNT(*) FILTER (
        WHERE "range_start" >= TIMESTAMPTZ '2026-03-01 00:00:00+01'
          AND "range_end"   <= TIMESTAMPTZ '2026-06-01 00:00:00+02'
    ) AS "nb_partitions_incluses"
FROM "partitions";

\qecho RESULT (max 25 rows):
WITH "partitions" AS (
    SELECT
        c.relname AS "partition_name",
        (regexp_match(pg_get_constraintdef(con.oid), '>= ''([^'']+)'''))[1]::timestamptz AS "range_start",
        (regexp_match(pg_get_constraintdef(con.oid), '< ''([^'']+)'''))[1]::timestamptz  AS "range_end"
    FROM pg_inherits i
    JOIN pg_class c        ON c.oid = i.inhrelid
    JOIN pg_constraint con ON con.conrelid = c.oid
    WHERE i.inhparent = 'public.telemetrie'::regclass
      AND con.contype = 'c'
)
SELECT
    COUNT(*) FILTER (
        WHERE "range_end"   > TIMESTAMPTZ '2026-03-01 00:00:00+01'
          AND "range_start" < TIMESTAMPTZ '2026-06-01 00:00:00+02'
    ) AS "nb_partitions_chevauchement",
    COUNT(*) FILTER (
        WHERE "range_start" >= TIMESTAMPTZ '2026-03-01 00:00:00+01'
          AND "range_end"   <= TIMESTAMPTZ '2026-06-01 00:00:00+02'
    ) AS "nb_partitions_incluses"
FROM "partitions";

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [8b] SQL TimescaleDB : Chunks chevauchant la période (timescaledb_information.chunks) ---
QUERY:
  SELECT COUNT(*) AS "nb_chunks_chevauchement"
  FROM timescaledb_information.chunks
  WHERE hypertable_name = 'telemetrie'
    AND range_end   > TIMESTAMPTZ '2026-03-01 00:00:00+01'
    AND range_start < TIMESTAMPTZ '2026-06-01 00:00:00+02';

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) AS "nb_chunks_chevauchement"
FROM timescaledb_information.chunks
WHERE hypertable_name = 'telemetrie'
  AND range_end   > TIMESTAMPTZ '2026-03-01 00:00:00+01'
  AND range_start < TIMESTAMPTZ '2026-06-01 00:00:00+02';

\qecho RESULT (max 25 rows):
SELECT COUNT(*) AS "nb_chunks_chevauchement"
FROM timescaledb_information.chunks
WHERE hypertable_name = 'telemetrie'
  AND range_end   > TIMESTAMPTZ '2026-03-01 00:00:00+01'
  AND range_start < TIMESTAMPTZ '2026-06-01 00:00:00+02';

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [8c] SQL TimescaleDB : Chunks strictement inclus (show_chunks) ---
QUERY:
  SELECT COUNT(*) AS "nb_chunks_inclus"
  FROM show_chunks(
      'telemetrie',
      newer_than => TIMESTAMPTZ '2026-03-01 00:00:00+01',
      older_than => TIMESTAMPTZ '2026-06-01 00:00:00+02'
  );

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) AS "nb_chunks_inclus"
FROM show_chunks(
    'telemetrie',
    newer_than => TIMESTAMPTZ '2026-03-01 00:00:00+01',
    older_than => TIMESTAMPTZ '2026-06-01 00:00:00+02'
);

\qecho RESULT (max 25 rows):
SELECT COUNT(*) AS "nb_chunks_inclus"
FROM show_chunks(
    'telemetrie',
    newer_than => TIMESTAMPTZ '2026-03-01 00:00:00+01',
    older_than => TIMESTAMPTZ '2026-06-01 00:00:00+02'
);


-- ============================================================================
-- PRÉPARATION DES EXERCICES 9 ET 10 : remise à l'état initial (script rejouable)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

------------------------------------------------------------------------------
PRÉPARATION DES EXERCICES 9 ET 10 : remise à l'état initial (script rejouable)
  L'exercice 10 laisse la table compressée, avec une politique à 7 jours. Pour que
  l'exercice 9 montre toujours l'état « actuel » d'une table pas encore compressée,
  on commence par :
    - supprimer la politique de compression (columnstore)
    - décompresser tous les chunks (retour au rowstore)
    - remettre le chunk_time_interval à sa valeur initiale (variable ex9_chunk_interval)
  Cette étape peut durer quelques minutes (décompression de toute la table).
  set_chunk_time_interval ne modifie que les chunks créés ensuite.
------------------------------------------------------------------------------

--- [9-prep] SQL TimescaleDB : Remise à l'état initial (politique, chunks, intervalle) ---
QUERY:
  CALL remove_columnstore_policy('telemetrie', if_exists => TRUE);
  WITH "decompresses" AS MATERIALIZED (
      SELECT c::text AS "chunk", decompress_chunk(c, true)
      FROM show_chunks('telemetrie') AS c
  )
  SELECT COUNT(*) AS "chunks_parcourus" FROM "decompresses";
  SELECT set_chunk_time_interval('telemetrie', :'ex9_chunk_interval'::interval);

EXECUTION PLAN : N/A (DDL / appels de procédures TimescaleDB)
EXECUTION TIME & RESULT:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

CALL remove_columnstore_policy('telemetrie', if_exists => TRUE);
WITH "decompresses" AS MATERIALIZED (
    SELECT c::text AS "chunk", decompress_chunk(c, true)
    FROM show_chunks('telemetrie') AS c
)
SELECT COUNT(*) AS "chunks_parcourus" FROM "decompresses";
SELECT set_chunk_time_interval('telemetrie', :'ex9_chunk_interval'::interval);

\set ECHO none
\timing off

-- ============================================================================
-- EXERCICE 9 : État de la compression de la table actuellement
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 9 : État de la compression de la table actuellement
Différence Relationnel vs TimescaleDB :
  - PostgreSQL relationnel n'a pas de compression colonnaire par partition
    (seule la taille disque cumulée est consultable via pg_total_relation_size).
  - TimescaleDB fournit hypertable_compression_stats(), dimensions,
    compression_settings, jobs et chunks (is_compressed).
  - L'état affiché est celui obtenu après la remise à l'état initial ci-dessus
    (aucune politique, aucun chunk compressé) : le résultat est le même à chaque exécution.
==============================================================================

--- [9a] SQL relationnel : Taille disque cumulée des partitions (pg_inherits) ---
QUERY:
  SELECT
      COUNT(*)                                              AS "nb_partitions",
      pg_size_pretty(SUM(pg_total_relation_size(inhrelid))) AS "taille_totale_partitions"
  FROM pg_inherits
  WHERE inhparent = 'public.telemetrie'::regclass;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    COUNT(*)                                              AS "nb_partitions",
    pg_size_pretty(SUM(pg_total_relation_size(inhrelid))) AS "taille_totale_partitions"
FROM pg_inherits
WHERE inhparent = 'public.telemetrie'::regclass;

\qecho RESULT (max 25 rows):
SELECT
    COUNT(*)                                              AS "nb_partitions",
    pg_size_pretty(SUM(pg_total_relation_size(inhrelid))) AS "taille_totale_partitions"
FROM pg_inherits
WHERE inhparent = 'public.telemetrie'::regclass;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [9b] SQL TimescaleDB : Statistiques globales de compression ---
QUERY:
  SELECT
      total_chunks,
      number_compressed_chunks,
      pg_size_pretty(before_compression_total_bytes) AS "taille_avant_compression",
      pg_size_pretty(after_compression_total_bytes)  AS "taille_apres_compression",
      ROUND((1.0 - after_compression_total_bytes::numeric / NULLIF(before_compression_total_bytes, 0)) * 100, 2) AS "taux_compression_pct"
  FROM hypertable_compression_stats('telemetrie');

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    total_chunks,
    number_compressed_chunks,
    pg_size_pretty(before_compression_total_bytes) AS "taille_avant_compression",
    pg_size_pretty(after_compression_total_bytes)  AS "taille_apres_compression",
    ROUND(
        (1.0 - after_compression_total_bytes::numeric / NULLIF(before_compression_total_bytes, 0)) * 100,
        2
    ) AS "taux_compression_pct"
FROM hypertable_compression_stats('telemetrie');

\qecho RESULT (max 25 rows):
SELECT
    total_chunks,
    number_compressed_chunks,
    pg_size_pretty(before_compression_total_bytes) AS "taille_avant_compression",
    pg_size_pretty(after_compression_total_bytes)  AS "taille_apres_compression",
    ROUND(
        (1.0 - after_compression_total_bytes::numeric / NULLIF(before_compression_total_bytes, 0)) * 100,
        2
    ) AS "taux_compression_pct"
FROM hypertable_compression_stats('telemetrie');

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [9c] SQL TimescaleDB : Taille de chunk, paramètres columnstore et jobs ---
QUERY:
  SELECT column_name, time_interval AS "taille_chunk"
  FROM timescaledb_information.dimensions
  WHERE hypertable_name = 'telemetrie';

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    column_name,
    time_interval AS "taille_chunk"
FROM timescaledb_information.dimensions
WHERE hypertable_name = 'telemetrie';

\qecho RESULT (max 25 rows):
SELECT
    column_name,
    time_interval AS "taille_chunk"
FROM timescaledb_information.dimensions
WHERE hypertable_name = 'telemetrie';

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
QUERY:
  SELECT attname AS "colonne", segmentby_column_index, orderby_column_index, orderby_asc
  FROM timescaledb_information.compression_settings
  WHERE hypertable_name = 'telemetrie'
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    attname AS "colonne",
    segmentby_column_index,
    orderby_column_index,
    orderby_asc
FROM timescaledb_information.compression_settings
WHERE hypertable_name = 'telemetrie'
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    attname AS "colonne",
    segmentby_column_index,
    orderby_column_index,
    orderby_asc
FROM timescaledb_information.compression_settings
WHERE hypertable_name = 'telemetrie'
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
QUERY:
  SELECT job_id, proc_name, schedule_interval, config
  FROM timescaledb_information.jobs
  WHERE hypertable_name = 'telemetrie'
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    job_id,
    proc_name,
    schedule_interval,
    config
FROM timescaledb_information.jobs
WHERE hypertable_name = 'telemetrie'
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    job_id,
    proc_name,
    schedule_interval,
    config
FROM timescaledb_information.jobs
WHERE hypertable_name = 'telemetrie'
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [9d] SQL TimescaleDB : État de compression des 25 chunks les plus récents ---
QUERY:
  SELECT chunk_name, range_start, range_end, is_compressed
  FROM timescaledb_information.chunks
  WHERE hypertable_name = 'telemetrie'
  ORDER BY range_start DESC
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    chunk_name,
    range_start,
    range_end,
    is_compressed
FROM timescaledb_information.chunks
WHERE hypertable_name = 'telemetrie'
ORDER BY range_start DESC
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    chunk_name,
    range_start,
    range_end,
    is_compressed
FROM timescaledb_information.chunks
WHERE hypertable_name = 'telemetrie'
ORDER BY range_start DESC
LIMIT 25;


-- ============================================================================
-- EXERCICE 10 : Compression pour les dates > 7 jours (attention taille partition)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 10 : Compression pour les dates plus anciennes que 7 jours
              (attention à la taille de la partition)
Différence Relationnel vs TimescaleDB :
  - Fonctionnalité 100% spécifique à TimescaleDB (inexistante en PG standard).
  - ATTENTION TAILLE DE PARTITION (chunk_time_interval) :
    Un chunk n'est compressé que lorsque sa borne supérieure range_end est
    plus ancienne que compress_after. Avec un chunk de 7 jours et compress_after
    à 7 jours, une donnée attend donc jusqu'à 14 jours avant d'être compressée.
    La variable ex10_chunk_interval (en tête de fichier) choisit l'intervalle des
    chunks créés ensuite : '7 days' (défaut, valeur de l'énoncé, délai maximal
    14 jours) ou '1 day' (chunks plus petits, délai maximal 8 jours).
    La valeur utilisée est affichée par la requête [10a] ; les chunks existants
    ne sont pas modifiés par set_chunk_time_interval.
==============================================================================

--- [10a] SQL TimescaleDB : Configuration chunk_time_interval (variable ex10_chunk_interval) et politique '7 days' ---
QUERY:
  SELECT set_chunk_time_interval('telemetrie', :'ex10_chunk_interval'::interval);
  ALTER TABLE "telemetrie" SET (
      timescaledb.enable_columnstore = true,
      timescaledb.segmentby          = 'datasource',
      timescaledb.orderby            = 'time DESC'
  );
  CALL remove_columnstore_policy('telemetrie', if_exists => TRUE);
  CALL add_columnstore_policy('telemetrie', after => INTERVAL '7 days', if_not_exists => TRUE);

EXECUTION PLAN : N/A (DDL / appels de procédures TimescaleDB)
EXECUTION TIME & RESULT:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

SELECT clock_timestamp() AS t10a_start \gset
SELECT set_chunk_time_interval('telemetrie', :'ex10_chunk_interval'::interval);
ALTER TABLE "telemetrie" SET (
    timescaledb.enable_columnstore = true,
    timescaledb.segmentby          = 'datasource',
    timescaledb.orderby            = 'time DESC'
);
CALL remove_columnstore_policy('telemetrie', if_exists => TRUE);
CALL add_columnstore_policy('telemetrie', after => INTERVAL '7 days', if_not_exists => TRUE);
SELECT
    '10a - Configuration chunk_interval=' || :'ex10_chunk_interval' || ' & policy=7 days' AS "operation",
    ROUND(EXTRACT(EPOCH FROM (clock_timestamp() - :'t10a_start'::timestamptz)) * 1000, 3) AS "execution_time_ms";

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [10b] SQL TimescaleDB : Compression des chunks existants > 7 jours (affichage max 25) ---
QUERY:
  WITH "compressed" AS MATERIALIZED (
      SELECT
          c::text AS "chunk_compresse",
          compress_chunk(c, if_not_compressed => TRUE)
      FROM show_chunks('telemetrie', older_than => INTERVAL '7 days') AS c
  )
  SELECT *
  FROM "compressed"
  ORDER BY "chunk_compresse" DESC
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
WITH "compressed" AS MATERIALIZED (
    SELECT
        c::text AS "chunk_compresse",
        compress_chunk(c, if_not_compressed => TRUE)
    FROM show_chunks('telemetrie', older_than => INTERVAL '7 days') AS c
)
SELECT *
FROM "compressed"
ORDER BY "chunk_compresse" DESC
LIMIT 25;

\qecho RESULT (max 25 rows):
WITH "compressed" AS MATERIALIZED (
    SELECT
        c::text AS "chunk_compresse",
        compress_chunk(c, if_not_compressed => TRUE)
    FROM show_chunks('telemetrie', older_than => INTERVAL '7 days') AS c
)
SELECT *
FROM "compressed"
ORDER BY "chunk_compresse" DESC
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [10c] SQL TimescaleDB : Vérification finale (intervalle, politique et stats) ---
QUERY:
  SELECT
      d.column_name,
      d.time_interval AS "nouvelle_taille_chunk",
      j.job_id,
      j.proc_name,
      j.config        AS "politique_active"
  FROM timescaledb_information.dimensions d
  LEFT JOIN timescaledb_information.jobs j
         ON j.hypertable_name = d.hypertable_name
  WHERE d.hypertable_name = 'telemetrie'
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    d.column_name,
    d.time_interval AS "nouvelle_taille_chunk",
    j.job_id,
    j.proc_name,
    j.config        AS "politique_active"
FROM timescaledb_information.dimensions d
LEFT JOIN timescaledb_information.jobs j
       ON j.hypertable_name = d.hypertable_name
WHERE d.hypertable_name = 'telemetrie'
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    d.column_name,
    d.time_interval AS "nouvelle_taille_chunk",
    j.job_id,
    j.proc_name,
    j.config        AS "politique_active"
FROM timescaledb_information.dimensions d
LEFT JOIN timescaledb_information.jobs j
       ON j.hypertable_name = d.hypertable_name
WHERE d.hypertable_name = 'telemetrie'
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
QUERY:
  SELECT
      total_chunks,
      number_compressed_chunks,
      pg_size_pretty(before_compression_total_bytes) AS "taille_avant_compression",
      pg_size_pretty(after_compression_total_bytes)  AS "taille_apres_compression",
      ROUND((1.0 - after_compression_total_bytes::numeric / NULLIF(before_compression_total_bytes, 0)) * 100, 2) AS "taux_compression_pct"
  FROM hypertable_compression_stats('telemetrie');

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    total_chunks,
    number_compressed_chunks,
    pg_size_pretty(before_compression_total_bytes) AS "taille_avant_compression",
    pg_size_pretty(after_compression_total_bytes)  AS "taille_apres_compression",
    ROUND(
        (1.0 - after_compression_total_bytes::numeric / NULLIF(before_compression_total_bytes, 0)) * 100,
        2
    ) AS "taux_compression_pct"
FROM hypertable_compression_stats('telemetrie');

\qecho RESULT (max 25 rows):
SELECT
    total_chunks,
    number_compressed_chunks,
    pg_size_pretty(before_compression_total_bytes) AS "taille_avant_compression",
    pg_size_pretty(after_compression_total_bytes)  AS "taille_apres_compression",
    ROUND(
        (1.0 - after_compression_total_bytes::numeric / NULLIF(before_compression_total_bytes, 0)) * 100,
        2
    ) AS "taux_compression_pct"
FROM hypertable_compression_stats('telemetrie');

-- ============================================================================
-- EXERCICE 11 : Métadonnées et tailles de l'hypertable (PDF p. 3)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 11 : Métadonnées et tailles de l'hypertable (PDF p. 3)
Différence Relationnel vs TimescaleDB :
  - PostgreSQL : tailles cumulées via pg_inherits + pg_table_size / pg_indexes_size
    / pg_total_relation_size (ne comptabilise pas les chunks compressés internes).
  - TimescaleDB : hypertable_size(), hypertable_detailed_size() et
    chunks_detailed_size() incluent les données compressées (TOAST columnstore).
==============================================================================

--- [11a] SQL TimescaleDB : Vérification des extensions et statut hypertable ---
QUERY:
  SELECT extname, extversion
  FROM pg_extension
  WHERE extname IN ('timescaledb', 'timescaledb_toolkit')
  ORDER BY extname;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT extname, extversion
FROM pg_extension
WHERE extname IN ('timescaledb', 'timescaledb_toolkit')
ORDER BY extname;

\qecho RESULT (max 25 rows):
SELECT extname, extversion
FROM pg_extension
WHERE extname IN ('timescaledb', 'timescaledb_toolkit')
ORDER BY extname;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
QUERY:
  SELECT hypertable_schema, hypertable_name, num_dimensions, num_chunks, compression_enabled
  FROM timescaledb_information.hypertables
  WHERE hypertable_name = 'telemetrie';

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT hypertable_schema, hypertable_name, num_dimensions, num_chunks, compression_enabled
FROM timescaledb_information.hypertables
WHERE hypertable_name = 'telemetrie';

\qecho RESULT (max 25 rows):
SELECT hypertable_schema, hypertable_name, num_dimensions, num_chunks, compression_enabled
FROM timescaledb_information.hypertables
WHERE hypertable_name = 'telemetrie';

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [11b] SQL relationnel vs TimescaleDB : Taille totale et détaillée (table / index / toast) ---
QUERY (SQL relationnel):
  SELECT
      pg_size_pretty(SUM(pg_relation_size(inhrelid)))                                       AS "table_size",
      pg_size_pretty(SUM(pg_indexes_size(inhrelid)))                                        AS "index_size",
      pg_size_pretty(SUM(pg_table_size(inhrelid) - pg_relation_size(inhrelid)))             AS "toast_size",
      pg_size_pretty(SUM(pg_total_relation_size(inhrelid)))                                 AS "total_size"
  FROM pg_inherits
  WHERE inhparent = 'public.telemetrie'::regclass;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    pg_size_pretty(SUM(pg_relation_size(inhrelid)))                           AS "table_size",
    pg_size_pretty(SUM(pg_indexes_size(inhrelid)))                            AS "index_size",
    pg_size_pretty(SUM(pg_table_size(inhrelid) - pg_relation_size(inhrelid))) AS "toast_size",
    pg_size_pretty(SUM(pg_total_relation_size(inhrelid)))                     AS "total_size"
FROM pg_inherits
WHERE inhparent = 'public.telemetrie'::regclass;

\qecho RESULT (max 25 rows):
SELECT
    pg_size_pretty(SUM(pg_relation_size(inhrelid)))                           AS "table_size",
    pg_size_pretty(SUM(pg_indexes_size(inhrelid)))                            AS "index_size",
    pg_size_pretty(SUM(pg_table_size(inhrelid) - pg_relation_size(inhrelid))) AS "toast_size",
    pg_size_pretty(SUM(pg_total_relation_size(inhrelid)))                     AS "total_size"
FROM pg_inherits
WHERE inhparent = 'public.telemetrie'::regclass;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
QUERY (SQL TimescaleDB):
  SELECT
      pg_size_pretty(hypertable_size('telemetrie')) AS "hypertable_size",
      pg_size_pretty(table_bytes)                   AS "table_size",
      pg_size_pretty(index_bytes)                   AS "index_size",
      pg_size_pretty(toast_bytes)                   AS "toast_size",
      pg_size_pretty(total_bytes)                   AS "total_size"
  FROM hypertable_detailed_size('telemetrie');

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    pg_size_pretty(hypertable_size('telemetrie')) AS "hypertable_size",
    pg_size_pretty(table_bytes)                   AS "table_size",
    pg_size_pretty(index_bytes)                   AS "index_size",
    pg_size_pretty(toast_bytes)                   AS "toast_size",
    pg_size_pretty(total_bytes)                   AS "total_size"
FROM hypertable_detailed_size('telemetrie');

\qecho RESULT (max 25 rows):
SELECT
    pg_size_pretty(hypertable_size('telemetrie')) AS "hypertable_size",
    pg_size_pretty(table_bytes)                   AS "table_size",
    pg_size_pretty(index_bytes)                   AS "index_size",
    pg_size_pretty(toast_bytes)                   AS "toast_size",
    pg_size_pretty(total_bytes)                   AS "total_size"
FROM hypertable_detailed_size('telemetrie');

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [11c] SQL TimescaleDB : Taille par chunk (chunks_detailed_size, max 25) ---
QUERY:
  SELECT
      chunk_name,
      pg_size_pretty(table_bytes) AS "table_size",
      pg_size_pretty(index_bytes) AS "index_size",
      pg_size_pretty(toast_bytes) AS "toast_size",
      pg_size_pretty(total_bytes) AS "total_size"
  FROM chunks_detailed_size('telemetrie')
  ORDER BY chunk_name
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    chunk_name,
    pg_size_pretty(table_bytes) AS "table_size",
    pg_size_pretty(index_bytes) AS "index_size",
    pg_size_pretty(toast_bytes) AS "toast_size",
    pg_size_pretty(total_bytes) AS "total_size"
FROM chunks_detailed_size('telemetrie')
ORDER BY chunk_name
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    chunk_name,
    pg_size_pretty(table_bytes) AS "table_size",
    pg_size_pretty(index_bytes) AS "index_size",
    pg_size_pretty(toast_bytes) AS "toast_size",
    pg_size_pretty(total_bytes) AS "total_size"
FROM chunks_detailed_size('telemetrie')
ORDER BY chunk_name
LIMIT 25;


-- ============================================================================
-- EXERCICE 12 : Panne du 2026-07-08 — time_bucket vs gapfill, locf, interpolate (PDF p. 5)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 12 : Panne du 2026-07-08 (06:00+00 -> 13:00+00) — Gapfill, LOCF, Interpolate (PDF p. 5)
Différence Relationnel vs TimescaleDB :
  - Sans gapfill (time_bucket), les tranches vides entre 08:10+00 (10:10+02) et
    11:10+00 (13:10+02) n'apparaissent pas.
  - PostgreSQL relationnel doit générer une grille via generate_series() + LEFT JOIN
    et reconstruire locf/interpolate par fonctions fenêtres imbriquées.
  - TimescaleDB fournit nativement time_bucket_gapfill(), locf() et interpolate().
    (Note : OFFSET 11 LIMIT 25 centre la fenêtre sur l'avant-panne, la panne et la reprise.)
==============================================================================

--- [12a] SQL TimescaleDB : Sans gapfill (time_bucket 10 min sur cpu_percent) ---
QUERY:
  SELECT
      time_bucket('10 minutes', "time") AS "bucket",
      ROUND(AVG("value")::numeric, 2)   AS "average"
  FROM "telemetrie"
  WHERE "datasource" = 'cpu_percent'
    AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
    AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
  GROUP BY "bucket"
  ORDER BY "bucket"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    time_bucket('10 minutes', "time") AS "bucket",
    ROUND(AVG("value")::numeric, 2)   AS "average"
FROM "telemetrie"
WHERE "datasource" = 'cpu_percent'
  AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
  AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
GROUP BY "bucket"
ORDER BY "bucket"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    time_bucket('10 minutes', "time") AS "bucket",
    ROUND(AVG("value")::numeric, 2)   AS "average"
FROM "telemetrie"
WHERE "datasource" = 'cpu_percent'
  AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
  AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
GROUP BY "bucket"
ORDER BY "bucket"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [12b] SQL relationnel vs TimescaleDB : Gapfill sur cpu_percent (tranches vides = NULL) ---
QUERY (SQL relationnel avec generate_series + LEFT JOIN):
  WITH "grille" AS (
      SELECT generate_series(
          TIMESTAMPTZ '2026-07-08 06:00:00+00',
          TIMESTAMPTZ '2026-07-08 12:50:00+00',
          INTERVAL '10 minutes'
      ) AS "bucket"
  )
  SELECT
      g."bucket",
      ROUND(AVG(t."value")::numeric, 2) AS "average",
      COUNT(t."value")                  AS "rows"
  FROM "grille" g
  LEFT JOIN "telemetrie" t
         ON t."datasource" = 'cpu_percent'
        AND t."time" >= g."bucket"
        AND t."time" <  g."bucket" + INTERVAL '10 minutes'
  GROUP BY g."bucket"
  ORDER BY g."bucket"
  OFFSET 11 LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
WITH "grille" AS (
    SELECT generate_series(
        TIMESTAMPTZ '2026-07-08 06:00:00+00',
        TIMESTAMPTZ '2026-07-08 12:50:00+00',
        INTERVAL '10 minutes'
    ) AS "bucket"
)
SELECT
    g."bucket",
    ROUND(AVG(t."value")::numeric, 2) AS "average",
    COUNT(t."value")                  AS "rows"
FROM "grille" g
LEFT JOIN "telemetrie" t
       ON t."datasource" = 'cpu_percent'
      AND t."time" >= g."bucket"
      AND t."time" <  g."bucket" + INTERVAL '10 minutes'
GROUP BY g."bucket"
ORDER BY g."bucket"
OFFSET 11 LIMIT 25;

\qecho RESULT (max 25 rows):
WITH "grille" AS (
    SELECT generate_series(
        TIMESTAMPTZ '2026-07-08 06:00:00+00',
        TIMESTAMPTZ '2026-07-08 12:50:00+00',
        INTERVAL '10 minutes'
    ) AS "bucket"
)
SELECT
    g."bucket",
    ROUND(AVG(t."value")::numeric, 2) AS "average",
    COUNT(t."value")                  AS "rows"
FROM "grille" g
LEFT JOIN "telemetrie" t
       ON t."datasource" = 'cpu_percent'
      AND t."time" >= g."bucket"
      AND t."time" <  g."bucket" + INTERVAL '10 minutes'
GROUP BY g."bucket"
ORDER BY g."bucket"
OFFSET 11 LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
QUERY (SQL TimescaleDB avec time_bucket_gapfill):
  SELECT
      time_bucket_gapfill('10 minutes', "time") AS "bucket",
      ROUND(AVG("value")::numeric, 2)           AS "average",
      COUNT("value")                            AS "rows"
  FROM "telemetrie"
  WHERE "datasource" = 'cpu_percent'
    AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
    AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
  GROUP BY "bucket"
  ORDER BY "bucket"
  OFFSET 11 LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    time_bucket_gapfill('10 minutes', "time") AS "bucket",
    ROUND(AVG("value")::numeric, 2)           AS "average",
    COUNT("value")                            AS "rows"
FROM "telemetrie"
WHERE "datasource" = 'cpu_percent'
  AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
  AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
GROUP BY "bucket"
ORDER BY "bucket"
OFFSET 11 LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    time_bucket_gapfill('10 minutes', "time") AS "bucket",
    ROUND(AVG("value")::numeric, 2)           AS "average",
    COUNT("value")                            AS "rows"
FROM "telemetrie"
WHERE "datasource" = 'cpu_percent'
  AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
  AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
GROUP BY "bucket"
ORDER BY "bucket"
OFFSET 11 LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [12c] SQL relationnel vs TimescaleDB : LOCF sur online_devices ---
QUERY (SQL relationnel avec generate_series + FIRST_VALUE sur groupes cumulés):
  WITH "raw" AS (
      SELECT
          g."bucket",
          AVG(t."value") AS "raw_avg"
      FROM generate_series(
          TIMESTAMPTZ '2026-07-08 06:00:00+00',
          TIMESTAMPTZ '2026-07-08 12:50:00+00',
          INTERVAL '10 minutes'
      ) AS g("bucket")
      LEFT JOIN "telemetrie" t
             ON t."datasource" = 'online_devices'
            AND t."time" >= g."bucket"
            AND t."time" <  g."bucket" + INTERVAL '10 minutes'
      GROUP BY g."bucket"
  ),
  "grouped" AS (
      SELECT
          "bucket",
          "raw_avg",
          COUNT("raw_avg") OVER (ORDER BY "bucket") AS "grp"
      FROM "raw"
  )
  SELECT
      "bucket",
      "raw_avg",
      FIRST_VALUE("raw_avg") OVER (PARTITION BY "grp" ORDER BY "bucket") AS "carried_forward"
  FROM "grouped"
  ORDER BY "bucket"
  OFFSET 11 LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
WITH "raw" AS (
    SELECT
        g."bucket",
        AVG(t."value") AS "raw_avg"
    FROM generate_series(
        TIMESTAMPTZ '2026-07-08 06:00:00+00',
        TIMESTAMPTZ '2026-07-08 12:50:00+00',
        INTERVAL '10 minutes'
    ) AS g("bucket")
    LEFT JOIN "telemetrie" t
           ON t."datasource" = 'online_devices'
          AND t."time" >= g."bucket"
          AND t."time" <  g."bucket" + INTERVAL '10 minutes'
    GROUP BY g."bucket"
),
"grouped" AS (
    SELECT
        "bucket",
        "raw_avg",
        COUNT("raw_avg") OVER (ORDER BY "bucket") AS "grp"
    FROM "raw"
)
SELECT
    "bucket",
    "raw_avg",
    FIRST_VALUE("raw_avg") OVER (PARTITION BY "grp" ORDER BY "bucket") AS "carried_forward"
FROM "grouped"
ORDER BY "bucket"
OFFSET 11 LIMIT 25;

\qecho RESULT (max 25 rows):
WITH "raw" AS (
    SELECT
        g."bucket",
        AVG(t."value") AS "raw_avg"
    FROM generate_series(
        TIMESTAMPTZ '2026-07-08 06:00:00+00',
        TIMESTAMPTZ '2026-07-08 12:50:00+00',
        INTERVAL '10 minutes'
    ) AS g("bucket")
    LEFT JOIN "telemetrie" t
           ON t."datasource" = 'online_devices'
          AND t."time" >= g."bucket"
          AND t."time" <  g."bucket" + INTERVAL '10 minutes'
    GROUP BY g."bucket"
),
"grouped" AS (
    SELECT
        "bucket",
        "raw_avg",
        COUNT("raw_avg") OVER (ORDER BY "bucket") AS "grp"
    FROM "raw"
)
SELECT
    "bucket",
    "raw_avg",
    FIRST_VALUE("raw_avg") OVER (PARTITION BY "grp" ORDER BY "bucket") AS "carried_forward"
FROM "grouped"
ORDER BY "bucket"
OFFSET 11 LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
QUERY (SQL TimescaleDB avec locf):
  SELECT
      time_bucket_gapfill('10 minutes', "time") AS "bucket",
      AVG("value")                              AS "raw_avg",
      locf(AVG("value"))                        AS "carried_forward"
  FROM "telemetrie"
  WHERE "datasource" = 'online_devices'
    AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
    AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
  GROUP BY "bucket"
  ORDER BY "bucket"
  OFFSET 11 LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    time_bucket_gapfill('10 minutes', "time") AS "bucket",
    AVG("value")                              AS "raw_avg",
    locf(AVG("value"))                        AS "carried_forward"
FROM "telemetrie"
WHERE "datasource" = 'online_devices'
  AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
  AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
GROUP BY "bucket"
ORDER BY "bucket"
OFFSET 11 LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    time_bucket_gapfill('10 minutes', "time") AS "bucket",
    AVG("value")                              AS "raw_avg",
    locf(AVG("value"))                        AS "carried_forward"
FROM "telemetrie"
WHERE "datasource" = 'online_devices'
  AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
  AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
GROUP BY "bucket"
ORDER BY "bucket"
OFFSET 11 LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [12d] SQL TimescaleDB : LOCF + Interpolation linéaire sur cpu_temperature (interpolate) ---
QUERY:
  SELECT
      time_bucket_gapfill('10 minutes', "time") AS "bucket",
      AVG("value")                              AS "raw_avg",
      locf(AVG("value"))                        AS "carried_forward",
      interpolate(AVG("value"))                 AS "interpolated"
  FROM "telemetrie"
  WHERE "datasource" = 'cpu_temperature'
    AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
    AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
  GROUP BY "bucket"
  ORDER BY "bucket"
  OFFSET 11 LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    time_bucket_gapfill('10 minutes', "time") AS "bucket",
    AVG("value")                              AS "raw_avg",
    locf(AVG("value"))                        AS "carried_forward",
    interpolate(AVG("value"))                 AS "interpolated"
FROM "telemetrie"
WHERE "datasource" = 'cpu_temperature'
  AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
  AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
GROUP BY "bucket"
ORDER BY "bucket"
OFFSET 11 LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    time_bucket_gapfill('10 minutes', "time") AS "bucket",
    AVG("value")                              AS "raw_avg",
    locf(AVG("value"))                        AS "carried_forward",
    interpolate(AVG("value"))                 AS "interpolated"
FROM "telemetrie"
WHERE "datasource" = 'cpu_temperature'
  AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
  AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
GROUP BY "bucket"
ORDER BY "bucket"
OFFSET 11 LIMIT 25;


-- ============================================================================
-- EXERCICE 13 : Fonctions TimescaleDB natives — first/last et histogram (PDF p. 1)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 13 : Fonctions TimescaleDB natives — first / last et histogram (PDF p. 1)
Différence Relationnel vs TimescaleDB :
  - Première / dernière valeur : fonctions fenêtres FIRST_VALUE / LAST_VALUE (PG)
    vs agrégats first(value, time) / last(value, time) (TimescaleDB).
  - Histogramme en N classes : width_bucket() + GROUP BY (PG) vs histogram() (TimescaleDB).
==============================================================================

--- [13a] SQL TimescaleDB : Première et dernière valeur par capteur (first / last) ---
QUERY:
  SELECT
      "datasource",
      MIN("time")            AS "premiere_date",
      first("value", "time") AS "premiere_valeur",
      MAX("time")            AS "derniere_date",
      last("value", "time")  AS "derniere_valeur"
  FROM "telemetrie"
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    MIN("time")            AS "premiere_date",
    first("value", "time") AS "premiere_valeur",
    MAX("time")            AS "derniere_date",
    last("value", "time")  AS "derniere_valeur"
FROM "telemetrie"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    MIN("time")            AS "premiere_date",
    first("value", "time") AS "premiere_valeur",
    MAX("time")            AS "derniere_date",
    last("value", "time")  AS "derniere_valeur"
FROM "telemetrie"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [13b] SQL relationnel vs TimescaleDB : Distribution en 10 classes (0..100) ---
QUERY (SQL relationnel avec width_bucket):
  SELECT
      "datasource",
      width_bucket("value", 0, 100, 10) AS "classe_1_a_10",
      COUNT(*)                          AS "nb_valeurs"
  FROM "telemetrie"
  WHERE "datasource" IN ('cpu_percent', 'memory_percent', 'disk_percent')
  GROUP BY "datasource", "classe_1_a_10"
  ORDER BY "datasource", "classe_1_a_10"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    width_bucket("value", 0, 100, 10) AS "classe_1_a_10",
    COUNT(*)                          AS "nb_valeurs"
FROM "telemetrie"
WHERE "datasource" IN ('cpu_percent', 'memory_percent', 'disk_percent')
GROUP BY "datasource", "classe_1_a_10"
ORDER BY "datasource", "classe_1_a_10"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    width_bucket("value", 0, 100, 10) AS "classe_1_a_10",
    COUNT(*)                          AS "nb_valeurs"
FROM "telemetrie"
WHERE "datasource" IN ('cpu_percent', 'memory_percent', 'disk_percent')
GROUP BY "datasource", "classe_1_a_10"
ORDER BY "datasource", "classe_1_a_10"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
QUERY (SQL TimescaleDB avec histogram):
  SELECT
      "datasource",
      histogram("value", 0, 100, 10) AS "histogram_10_buckets"
  FROM "telemetrie"
  WHERE "datasource" IN ('cpu_percent', 'memory_percent', 'disk_percent')
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    histogram("value", 0, 100, 10) AS "histogram_10_buckets"
FROM "telemetrie"
WHERE "datasource" IN ('cpu_percent', 'memory_percent', 'disk_percent')
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    histogram("value", 0, 100, 10) AS "histogram_10_buckets"
FROM "telemetrie"
WHERE "datasource" IN ('cpu_percent', 'memory_percent', 'disk_percent')
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;


-- ============================================================================
-- EXERCICE 14 : Statistiques timescaledb_toolkit — stats_agg, rolling, percentile_agg, time_weight (PDF p. 1)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 14 : Statistiques avancées timescaledb_toolkit (PDF p. 1)
  - stats_agg (+ average, stddev, num_vals, slope, corr) vs AVG/STDDEV/CORR/REGR_SLOPE
  - rolling(stats_agg) sur fenêtre glissante 24h vs fenêtre SQL standard
  - percentile_agg + approx_percentile vs percentile_cont (exact, plus lent)
  - time_weight + average (moyenne pondérée par le temps) vs AVG simple
==============================================================================

--- [14a] SQL relationnel vs Toolkit : Statistiques 1D et 2D (stats_agg) ---
QUERY (SQL relationnel):
  SELECT
      "datasource",
      COUNT("value")                                                     AS "n",
      ROUND(AVG("value")::numeric, 2)                                    AS "avg",
      ROUND(STDDEV_SAMP("value")::numeric, 2)                            AS "stddev",
      ROUND(CORR("value", EXTRACT(EPOCH FROM "time"))::numeric, 6)       AS "corr_time",
      REGR_SLOPE("value", EXTRACT(EPOCH FROM "time"))                    AS "slope_per_sec"
  FROM "telemetrie"
  WHERE "datasource" IN ('cpu_percent', 'cpu_temperature', 'memory_percent')
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    COUNT("value")                                               AS "n",
    ROUND(AVG("value")::numeric, 2)                              AS "avg",
    ROUND(STDDEV_SAMP("value")::numeric, 2)                      AS "stddev",
    ROUND(CORR("value", EXTRACT(EPOCH FROM "time"))::numeric, 6) AS "corr_time",
    REGR_SLOPE("value", EXTRACT(EPOCH FROM "time"))              AS "slope_per_sec"
FROM "telemetrie"
WHERE "datasource" IN ('cpu_percent', 'cpu_temperature', 'memory_percent')
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    COUNT("value")                                               AS "n",
    ROUND(AVG("value")::numeric, 2)                              AS "avg",
    ROUND(STDDEV_SAMP("value")::numeric, 2)                      AS "stddev",
    ROUND(CORR("value", EXTRACT(EPOCH FROM "time"))::numeric, 6) AS "corr_time",
    REGR_SLOPE("value", EXTRACT(EPOCH FROM "time"))              AS "slope_per_sec"
FROM "telemetrie"
WHERE "datasource" IN ('cpu_percent', 'cpu_temperature', 'memory_percent')
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
QUERY (SQL TimescaleDB Toolkit avec stats_agg):
  SELECT
      "datasource",
      num_vals(stats_agg("value"))                                            AS "n",
      ROUND(average(stats_agg("value"))::numeric, 2)                          AS "avg",
      ROUND(stddev(stats_agg("value"))::numeric, 2)                           AS "stddev",
      ROUND(corr(stats_agg("value", EXTRACT(EPOCH FROM "time")))::numeric, 6) AS "corr_time",
      slope(stats_agg("value", EXTRACT(EPOCH FROM "time")))                   AS "slope_per_sec"
  FROM "telemetrie"
  WHERE "datasource" IN ('cpu_percent', 'cpu_temperature', 'memory_percent')
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    num_vals(stats_agg("value"))                                            AS "n",
    ROUND(average(stats_agg("value"))::numeric, 2)                          AS "avg",
    ROUND(stddev(stats_agg("value"))::numeric, 2)                           AS "stddev",
    ROUND(corr(stats_agg("value", EXTRACT(EPOCH FROM "time")))::numeric, 6) AS "corr_time",
    slope(stats_agg("value", EXTRACT(EPOCH FROM "time")))                   AS "slope_per_sec"
FROM "telemetrie"
WHERE "datasource" IN ('cpu_percent', 'cpu_temperature', 'memory_percent')
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    num_vals(stats_agg("value"))                                            AS "n",
    ROUND(average(stats_agg("value"))::numeric, 2)                          AS "avg",
    ROUND(stddev(stats_agg("value"))::numeric, 2)                           AS "stddev",
    ROUND(corr(stats_agg("value", EXTRACT(EPOCH FROM "time")))::numeric, 6) AS "corr_time",
    slope(stats_agg("value", EXTRACT(EPOCH FROM "time")))                   AS "slope_per_sec"
FROM "telemetrie"
WHERE "datasource" IN ('cpu_percent', 'cpu_temperature', 'memory_percent')
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [14b] SQL TimescaleDB Toolkit : Fenêtre glissante 24h (rolling + stats_agg) ---
QUERY:
  WITH "hourly" AS (
      SELECT
          time_bucket('1 hour', "time") AS "heure",
          stats_agg("value")            AS "st"
      FROM "telemetrie"
      WHERE "datasource" = 'cpu_percent'
        AND "time" >= TIMESTAMPTZ '2026-11-01 00:00:00+01'
      GROUP BY "heure"
  )
  SELECT
      "heure",
      ROUND(average("st")::numeric, 2) AS "avg_1h",
      ROUND(average(rolling("st") OVER (ORDER BY "heure" RANGE BETWEEN INTERVAL '24 hours' PRECEDING AND CURRENT ROW))::numeric, 2) AS "rolling_avg_24h",
      ROUND(stddev(rolling("st") OVER (ORDER BY "heure" RANGE BETWEEN INTERVAL '24 hours' PRECEDING AND CURRENT ROW))::numeric, 2)  AS "rolling_stddev_24h"
  FROM "hourly"
  ORDER BY "heure" DESC
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
WITH "hourly" AS (
    SELECT
        time_bucket('1 hour', "time") AS "heure",
        stats_agg("value")            AS "st"
    FROM "telemetrie"
    WHERE "datasource" = 'cpu_percent'
      AND "time" >= TIMESTAMPTZ '2026-11-01 00:00:00+01'
    GROUP BY "heure"
)
SELECT
    "heure",
    ROUND(average("st")::numeric, 2) AS "avg_1h",
    ROUND(average(rolling("st") OVER (ORDER BY "heure" RANGE BETWEEN INTERVAL '24 hours' PRECEDING AND CURRENT ROW))::numeric, 2) AS "rolling_avg_24h",
    ROUND(stddev(rolling("st") OVER (ORDER BY "heure" RANGE BETWEEN INTERVAL '24 hours' PRECEDING AND CURRENT ROW))::numeric, 2)  AS "rolling_stddev_24h"
FROM "hourly"
ORDER BY "heure" DESC
LIMIT 25;

\qecho RESULT (max 25 rows):
WITH "hourly" AS (
    SELECT
        time_bucket('1 hour', "time") AS "heure",
        stats_agg("value")            AS "st"
    FROM "telemetrie"
    WHERE "datasource" = 'cpu_percent'
      AND "time" >= TIMESTAMPTZ '2026-11-01 00:00:00+01'
    GROUP BY "heure"
)
SELECT
    "heure",
    ROUND(average("st")::numeric, 2) AS "avg_1h",
    ROUND(average(rolling("st") OVER (ORDER BY "heure" RANGE BETWEEN INTERVAL '24 hours' PRECEDING AND CURRENT ROW))::numeric, 2) AS "rolling_avg_24h",
    ROUND(stddev(rolling("st") OVER (ORDER BY "heure" RANGE BETWEEN INTERVAL '24 hours' PRECEDING AND CURRENT ROW))::numeric, 2)  AS "rolling_stddev_24h"
FROM "hourly"
ORDER BY "heure" DESC
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [14c] SQL relationnel vs Toolkit : Percentiles (percentile_cont vs percentile_agg / approx_percentile) ---
QUERY (SQL relationnel exact avec percentile_cont):
  SELECT
      "datasource",
      ROUND((percentile_cont(0.50) WITHIN GROUP (ORDER BY "value"))::numeric, 2) AS "p50",
      ROUND((percentile_cont(0.95) WITHIN GROUP (ORDER BY "value"))::numeric, 2) AS "p95",
      ROUND((percentile_cont(0.99) WITHIN GROUP (ORDER BY "value"))::numeric, 2) AS "p99"
  FROM "telemetrie"
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    ROUND((percentile_cont(0.50) WITHIN GROUP (ORDER BY "value"))::numeric, 2) AS "p50",
    ROUND((percentile_cont(0.95) WITHIN GROUP (ORDER BY "value"))::numeric, 2) AS "p95",
    ROUND((percentile_cont(0.99) WITHIN GROUP (ORDER BY "value"))::numeric, 2) AS "p99"
FROM "telemetrie"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    ROUND((percentile_cont(0.50) WITHIN GROUP (ORDER BY "value"))::numeric, 2) AS "p50",
    ROUND((percentile_cont(0.95) WITHIN GROUP (ORDER BY "value"))::numeric, 2) AS "p95",
    ROUND((percentile_cont(0.99) WITHIN GROUP (ORDER BY "value"))::numeric, 2) AS "p99"
FROM "telemetrie"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
QUERY (SQL TimescaleDB Toolkit avec percentile_agg + approx_percentile):
  SELECT
      "datasource",
      ROUND(approx_percentile(0.50, percentile_agg("value"))::numeric, 2) AS "p50",
      ROUND(approx_percentile(0.95, percentile_agg("value"))::numeric, 2) AS "p95",
      ROUND(approx_percentile(0.99, percentile_agg("value"))::numeric, 2) AS "p99"
  FROM "telemetrie"
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    ROUND(approx_percentile(0.50, percentile_agg("value"))::numeric, 2) AS "p50",
    ROUND(approx_percentile(0.95, percentile_agg("value"))::numeric, 2) AS "p95",
    ROUND(approx_percentile(0.99, percentile_agg("value"))::numeric, 2) AS "p99"
FROM "telemetrie"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    ROUND(approx_percentile(0.50, percentile_agg("value"))::numeric, 2) AS "p50",
    ROUND(approx_percentile(0.95, percentile_agg("value"))::numeric, 2) AS "p95",
    ROUND(approx_percentile(0.99, percentile_agg("value"))::numeric, 2) AS "p99"
FROM "telemetrie"
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [14d] SQL TimescaleDB Toolkit : Moyenne pondérée par le temps (time_weight + average) ---
QUERY:
  SELECT
      "datasource",
      ROUND(AVG("value")::numeric, 3)                                       AS "avg_simple",
      ROUND(average(time_weight('Linear', "time", "value"))::numeric, 3)    AS "avg_time_weighted"
  FROM "telemetrie"
  WHERE "datasource" IN ('cpu_percent', 'cpu_temperature', 'memory_percent')
  GROUP BY "datasource"
  ORDER BY "datasource"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    "datasource",
    ROUND(AVG("value")::numeric, 3)                                    AS "avg_simple",
    ROUND(average(time_weight('Linear', "time", "value"))::numeric, 3) AS "avg_time_weighted"
FROM "telemetrie"
WHERE "datasource" IN ('cpu_percent', 'cpu_temperature', 'memory_percent')
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    "datasource",
    ROUND(AVG("value")::numeric, 3)                                    AS "avg_simple",
    ROUND(average(time_weight('Linear', "time", "value"))::numeric, 3) AS "avg_time_weighted"
FROM "telemetrie"
WHERE "datasource" IN ('cpu_percent', 'cpu_temperature', 'memory_percent')
GROUP BY "datasource"
ORDER BY "datasource"
LIMIT 25;


-- ============================================================================
-- EXERCICE 15 : Séries temporelles avancées timescaledb_toolkit (PDF p. 1)
-- ============================================================================
\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
EXERCICE 15 : Séries temporelles avancées timescaledb_toolkit (PDF p. 1)
  - candlestick_agg (+ open, high, low, close) : OHLC par jour
  - lttb : downsampling conservant la forme visuelle de la courbe (25 points)
  - heartbeat_agg (+ uptime, downtime, dead_ranges) : périodes sans donnée
  - state_agg (+ duration_in, state_periods) : durée et périodes par état
==============================================================================

--- [15a] SQL TimescaleDB Toolkit : OHLC par jour sur cpu_temperature (candlestick_agg) ---
QUERY:
  SELECT
      time_bucket('1 day', "time", 'Europe/Luxembourg') AS "jour",
      open(candlestick_agg("time", "value", 1.0))       AS "open",
      high(candlestick_agg("time", "value", 1.0))       AS "high",
      low(candlestick_agg("time", "value", 1.0))        AS "low",
      close(candlestick_agg("time", "value", 1.0))      AS "close"
  FROM "telemetrie"
  WHERE "datasource" = 'cpu_temperature'
  GROUP BY "jour"
  ORDER BY "jour" DESC
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT
    time_bucket('1 day', "time", 'Europe/Luxembourg') AS "jour",
    open(candlestick_agg("time", "value", 1.0))       AS "open",
    high(candlestick_agg("time", "value", 1.0))       AS "high",
    low(candlestick_agg("time", "value", 1.0))        AS "low",
    close(candlestick_agg("time", "value", 1.0))      AS "close"
FROM "telemetrie"
WHERE "datasource" = 'cpu_temperature'
GROUP BY "jour"
ORDER BY "jour" DESC
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT
    time_bucket('1 day', "time", 'Europe/Luxembourg') AS "jour",
    open(candlestick_agg("time", "value", 1.0))       AS "open",
    high(candlestick_agg("time", "value", 1.0))       AS "high",
    low(candlestick_agg("time", "value", 1.0))        AS "low",
    close(candlestick_agg("time", "value", 1.0))      AS "close"
FROM "telemetrie"
WHERE "datasource" = 'cpu_temperature'
GROUP BY "jour"
ORDER BY "jour" DESC
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [15b] SQL TimescaleDB Toolkit : Downsampling visuel en 25 points (lttb) ---
QUERY:
  SELECT pt."time", pt."value"
  FROM unnest((
      SELECT lttb("time", "value", 25)
      FROM "telemetrie"
      WHERE "datasource" = 'cpu_temperature'
  )) AS pt("time", "value")
  ORDER BY pt."time"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
SELECT pt."time", pt."value"
FROM unnest((
    SELECT lttb("time", "value", 25)
    FROM "telemetrie"
    WHERE "datasource" = 'cpu_temperature'
)) AS pt("time", "value")
ORDER BY pt."time"
LIMIT 25;

\qecho RESULT (max 25 rows):
SELECT pt."time", pt."value"
FROM unnest((
    SELECT lttb("time", "value", 25)
    FROM "telemetrie"
    WHERE "datasource" = 'cpu_temperature'
)) AS pt("time", "value")
ORDER BY pt."time"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [15c] SQL TimescaleDB Toolkit : Disponibilité et plages sans donnée (heartbeat_agg) ---
QUERY:
  WITH "hb" AS (
      SELECT heartbeat_agg(
          "time",
          TIMESTAMPTZ '2026-07-08 06:00:00+00',
          INTERVAL '7 hours',
          INTERVAL '5 minutes'
      ) AS "agg"
      FROM "telemetrie"
      WHERE "datasource" = 'cpu_percent'
        AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
        AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
  )
  SELECT
      uptime("agg")      AS "uptime",
      downtime("agg")    AS "downtime",
      dead_ranges("agg") AS "dead_ranges"
  FROM "hb"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
WITH "hb" AS (
    SELECT heartbeat_agg(
        "time",
        TIMESTAMPTZ '2026-07-08 06:00:00+00',
        INTERVAL '7 hours',
        INTERVAL '5 minutes'
    ) AS "agg"
    FROM "telemetrie"
    WHERE "datasource" = 'cpu_percent'
      AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
      AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
)
SELECT
    uptime("agg")      AS "uptime",
    downtime("agg")    AS "downtime",
    dead_ranges("agg") AS "dead_ranges"
FROM "hb"
LIMIT 25;

\qecho RESULT (max 25 rows):
WITH "hb" AS (
    SELECT heartbeat_agg(
        "time",
        TIMESTAMPTZ '2026-07-08 06:00:00+00',
        INTERVAL '7 hours',
        INTERVAL '5 minutes'
    ) AS "agg"
    FROM "telemetrie"
    WHERE "datasource" = 'cpu_percent'
      AND "time" >= TIMESTAMPTZ '2026-07-08 06:00:00+00'
      AND "time" <  TIMESTAMPTZ '2026-07-08 13:00:00+00'
)
SELECT
    uptime("agg")      AS "uptime",
    downtime("agg")    AS "downtime",
    dead_ranges("agg") AS "dead_ranges"
FROM "hb"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$
--- [15d] SQL TimescaleDB Toolkit : Durée et périodes par état (state_agg, duration_in, state_periods) ---
QUERY (état '0' sur cpu_percent + périodes de 12 appareils en ligne en nov. 2026):
  WITH "st_online" AS (
      SELECT state_agg("time", "value"::int::text) AS "agg"
      FROM "telemetrie"
      WHERE "datasource" = 'online_devices'
        AND "time" >= TIMESTAMPTZ '2026-11-01 00:00:00+01'
  )
  SELECT
      duration_in("agg", '12')   AS "duree_totale_12_online",
      state_periods("agg", '12') AS "periode_12_online"
  FROM "st_online"
  LIMIT 25;

EXECUTION PLAN & TIME:$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

EXPLAIN (ANALYZE, BUFFERS)
WITH "st_online" AS (
    SELECT state_agg("time", "value"::int::text) AS "agg"
    FROM "telemetrie"
    WHERE "datasource" = 'online_devices'
      AND "time" >= TIMESTAMPTZ '2026-11-01 00:00:00+01'
)
SELECT
    duration_in("agg", '12')   AS "duree_totale_12_online",
    state_periods("agg", '12') AS "periode_12_online"
FROM "st_online"
LIMIT 25;

\qecho RESULT (max 25 rows):
WITH "st_online" AS (
    SELECT state_agg("time", "value"::int::text) AS "agg"
    FROM "telemetrie"
    WHERE "datasource" = 'online_devices'
      AND "time" >= TIMESTAMPTZ '2026-11-01 00:00:00+01'
)
SELECT
    duration_in("agg", '12')   AS "duree_totale_12_online",
    state_periods("agg", '12') AS "periode_12_online"
FROM "st_online"
LIMIT 25;

\set ECHO none
\timing off
\pset format unaligned
\pset tuples_only on
SELECT $txt$

==============================================================================
FIN DU SPOOL
==============================================================================$txt$;
\pset tuples_only off
\pset format aligned
\set ECHO queries
\timing on

\set ECHO none
\timing off
