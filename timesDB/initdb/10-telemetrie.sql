-- Exécuté UNE fois, à la première initialisation du volume (entrypoint de l'image).
-- Les paramètres viennent de l'environnement du conteneur (.env) via \getenv.
\set ON_ERROR_STOP on

\getenv chunk_interval TELEMETRIE_CHUNK_INTERVAL
\getenv compress_after TELEMETRIE_COMPRESS_AFTER
\getenv retention      TELEMETRIE_RETENTION

CREATE EXTENSION IF NOT EXISTS timescaledb;

-- UUID7 : fonction native uuidv7() de PostgreSQL 18.
-- Clé primaire (id, time) : TimescaleDB impose que la colonne de partitionnement fasse partie des clés uniques.
CREATE TABLE IF NOT EXISTS telemetrie (
    id           uuid             NOT NULL DEFAULT uuidv7(),
    time         timestamptz      NOT NULL,
    device       uuid,
    value        double precision NOT NULL,
    datasource   text             NOT NULL,
    state        text             NOT NULL,
    manufacturer text             NOT NULL,
    model        text             NOT NULL,
    serial       text             NOT NULL,
    PRIMARY KEY (id, time)
);

SELECT create_hypertable(
    'telemetrie',
    by_range('time', :'chunk_interval'::interval),
    if_not_exists => TRUE
);

CREATE INDEX IF NOT EXISTS telemetrie_device_time_idx
    ON telemetrie (device, time DESC) WHERE device IS NOT NULL;
CREATE INDEX IF NOT EXISTS telemetrie_datasource_time_idx
    ON telemetrie (datasource, time DESC);

-- Compression (columnstore), optionnelle
SELECT (:'compress_after' <> '') AS do_compress \gset
\if :do_compress
    ALTER TABLE telemetrie SET (
        timescaledb.enable_columnstore = true,
        timescaledb.segmentby = 'datasource',
        timescaledb.orderby   = 'time DESC'
    );
    CALL add_columnstore_policy('telemetrie', after => :'compress_after'::interval, if_not_exists => TRUE);
\endif

-- Rétention, optionnelle
SELECT (:'retention' <> '') AS do_retention \gset
\if :do_retention
    SELECT add_retention_policy('telemetrie', drop_after => :'retention'::interval, if_not_exists => TRUE);
\endif
