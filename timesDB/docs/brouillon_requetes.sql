select max("time") "time" from telemetrie  ;
select "datasource", count(1)nb from telemetrie group by  "datasource";
select "datasource", ceil(avg(nb))nb from ( select count(1)nb, "datasource" from telemetrie group by "datasource",date("time")) group by "datasource" ;
select 


Liste des Datasources
Derniere rentrée
Moyenne par jour pour tous les capteurs
Trous dans les mesures (> 5 min sans donnée)
États différents de 0 ou null
Moyenne / min / max par heure pour un capteur
nombre de partitions (chuncks)
nombre de partitions entre 2 dates
etat de la compression de la table actuellement
mettre la compression en place pour les dates plus ancienne que 7 jours (attentions à la taille de la partition) 


CREATE MATERIALIZED VIEW sensor_5min WITH (timescaledb.continuous) AS
SELECT time_bucket('5 minutes', time) AS bucket, sensor_id,
AVG(temperature) AS avg_temp, MAX(temperature) AS max_temp
FROM sensor_readings
GROUP BY bucket, sensor_id;

SELECT sensor_id, AVG(temperature) FROM sensor_readings GROUP BY sensor_id;



WHERE time >= now() - interval '7 days'


SELECT time_bucket('5 minutes', time) AS bucket, sensor_id, AVG(temperature) AS avg_temp

time_bucket('1 minute', time), time_bucket('1 hour', time), time_bucket('1 day', time)
time_bucket('1 day', time, '06:00'::interval)

EXPLAIN ANALYZE

add_continuous_aggregate_policy

add_retention_policy('sensor_readings', INTERVAL '30 days').

add_compression_policy('sensor_readings', INTERVAL '7 days').
