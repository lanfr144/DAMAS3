-- Import CSV (lu sur l'entrée standard de psql). Utilisé par scripts/import-csv.sh
-- En-tête obligatoire, exactement : id,time,device,value,datasource,state,manufacturer,model,serial
--   id     : vide => généré (uuidv7)       device : vide => NULL
--   time   : ISO 8601 avec fuseau, ex. 2026-11-21T14:45:00+01:00
-- Tout ou rien : une ligne invalide annule l'ensemble de l'import.
-- Rechargement complet : psql -v reload=1 ... (la table est vidée dans la même transaction)
\set ON_ERROR_STOP on

BEGIN;

\if :{?reload}
    TRUNCATE telemetrie;
\endif

CREATE TEMP TABLE telemetrie_import (
    id text, time text, device text, value text,
    datasource text, state text, manufacturer text, model text, serial text
) ON COMMIT DROP;

\copy telemetrie_import FROM pstdin WITH (FORMAT csv, HEADER match)

INSERT INTO telemetrie (id, time, device, value, datasource, state, manufacturer, model, serial)
SELECT COALESCE(NULLIF(id, '')::uuid, uuidv7()),
       time::timestamptz,
       NULLIF(device, '')::uuid,
       value::double precision,
       datasource, state, manufacturer, model, serial
FROM telemetrie_import
ON CONFLICT DO NOTHING;

COMMIT;
