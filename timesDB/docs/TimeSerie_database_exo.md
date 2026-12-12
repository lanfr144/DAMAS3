               TimescaleDB
                Function                       Extension                                     What it does
time_bucket                                Timescaledb     groups timestamps into fixed buckets (with time zone, offset or origin)

time_bucket_gapfill, locf, interpolate     Timescaledb     also returns empty buckets, and fills them

first, last                                Timescaledb     value at the first / last timestamp of a group

histogram                                  Timescaledb     distribution of values in N buckets

stats_agg + average, stddev, num_vals,     Toolkit         statistics in 1 or 2 dimensions
slope, corr
Rolling                                    toolkit         combines stats_agg over a moving window

percentile_agg + approx_percentile         toolkit         approximate percentiles (fast on millions of rows)

time_weight + average                      toolkit         average weighted by time (irregular sampling)

candlestick_agg + open, high, low, close   toolkit         open / high / low / close per bucket

Lttb                                       toolkit         downsampling that keeps the shape of the curve (for charts)

heartbeat_agg + dead_ranges, uptime,   toolkit             periods without data
downtime
state_agg + duration_in, state_periods toolkit             time spent in a state, and the periods of that state
        Exercice
• Liste des Datasources
• Derniere rentrée
• Moyenne par jour pour tous les capteurs
• Trous dans les mesures (> 5 min sans donnée)
• États différents de 0 ou null
• Moyenne / min / max par heure pour un capteur

• Nombre de partitions (chuncks)
• Nombre de partitions entre 2 dates
• Etat de la compression de la table actuellement
• Mettre la compression en place pour les dates plus ancienne que 7 jours
  (attentions à la taille de la partition)
                Example Queries
• TimescaleDB extension installed
     •   SELECT extname, extversion FROM pg_extension WHERE extname = 'timescaledb';

• The table is a hypertable
     •   SELECT hypertable_schema, hypertable_name, num_dimensions, num_chunks, compression_enabled
         FROM timescaledb_information.hypertables
         WHERE hypertable_name = 'telemetrie';

• Partitioning column and chunk interval (expected: time, 7 days)
     •   SELECT column_name, column_type, dimension_type, time_interval
         FROM timescaledb_information.dimensions
         WHERE hypertable_name = 'telemetrie’;


• List of chunks
     •   SELECT chunk_name, range_start, range_end, is_compressed
         FROM timescaledb_information.chunks
         WHERE hypertable_name = 'telemetrie’
         ORDER BY range_start;

• Total size
     •   SELECT pg_size_pretty(hypertable_size('telemetrie'));

• Detailed size (table / index / toast)
     •   SELECT * FROM hypertable_detailed_size('telemetrie');

• Size per chunk
     •   SELECT chunk_name, pg_size_pretty(total_bytes) AS size
         FROM chunks_detailed_size('telemetrie’)
         ORDER BY chunk_name;

• Compression statistics
     •   SELECT * FROM hypertable_compression_stats('telemetrie');
         Example Queries
• Hourly average / min / max for one sensor
   • SELECT time_bucket('1 hour', time) AS hour, avg(value) AS average, min(value) AS
     min_value, max(value) AS max_value
     FROM telemetrie
     WHERE datasource = 'cpu_percent’
     AND time >= now() - INTERVAL '7 days’
     GROUP BY hour
     ORDER BY hour;
• Daily average for all sensors
   • SELECT time_bucket('1 day', time) AS day, datasource, avg(value) AS average
     FROM telemetrie
     GROUP BY day, datasource
     ORDER BY day, datasource;
• Gaps in measurements (> 5 min without data)
   • SELECT datasource, time AS after, next_time, next_time - time AS gap
     FROM (
        SELECT datasource, time, lead(time) OVER (PARTITION BY datasource ORDER BY time)
     AS next_time
        FROM telemetrie
     )t
     WHERE next_time - time > INTERVAL '5 minutes’
     ORDER BY gap DESC
     LIMIT 50;
                  Example Queries
•   Between 08:10 and 11:10, no row is returned: a chart would draw a straight line over the gap.
       •   SELECT time_bucket('10 minutes', time) AS bucket, round(avg(value)::numeric, 2) AS average
           FROM telemetrie
           WHERE datasource = 'cpu_percent’
            AND time >= '2026-07-08 06:00+00' AND time < '2026-07-08 13:00+00’
           GROUP BY bucket
           ORDER BY bucket;

•   With gapfill: every bucket is returned, the empty ones with NULL (time_bucket_gapfill)
       •   SELECT time_bucket_gapfill('10 minutes', time) AS bucket,
           round(avg(value)::numeric, 2) AS average,
            count(value)        AS rows
           FROM telemetrie
           WHERE datasource = 'cpu_percent’
            AND time >= '2026-07-08 06:00+00' AND time < '2026-07-08 13:00+00’
           GROUP BY bucket
           ORDER BY bucket;

•   Fill the empty buckets with the last known value (locf)
    locf = last observation carried forward. Good for values that stay the same until they change (counters of devices, states).
       •   SELECT time_bucket_gapfill('10 minutes', time) AS bucket, avg(value) AS raw_avg, locf(avg(value)) AS carried_forward
           FROM telemetrie
           WHERE datasource = 'online_devices’
            AND time >= '2026-07-08 06:00+00' AND time < '2026-07-08 13:00+00’
           GROUP BY bucket
           ORDER BY bucket;

•   Fill the empty buckets with a straight line between the neighbours (interpolate)
       •   SELECT time_bucket_gapfill('10 minutes', time) AS bucket,
              avg(value)       AS raw_avg,
              locf(avg(value))   AS carried_forward,
              interpolate(avg(value)) AS interpolated
           FROM telemetrie
           WHERE datasource = 'cpu_temperature’
            AND time >= '2026-07-08 06:00+00' AND time < '2026-07-08 13:00+00’
           GROUP BY bucket
           ORDER BY bucket;
