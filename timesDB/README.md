# timesDB : TimeSerieDatabase

> Projet du dépôt [DAMAS3](../README.md), dossier `timesDB/` (ancien dépôt `TimeSerieDatabase`, historique conservé).
> `queries_spool.txt` remplace l'ancien `Spool_out.docx`, qui en était une mise en page Word.

A self-contained Docker environment for the **DAMAS3 time-series database exercises**: TimescaleDB-HA on
PostgreSQL 18, with pgAdmin and pgweb, a `telemetrie` hypertable loaded from CSV files, and the 15 exercises
(SQL + execution plans + results).

| Component | Image (default) | Role |
|-----------|-----------------|------|
| `db` | `timescale/timescaledb-ha:pg18` | PostgreSQL 18 + TimescaleDB + TimescaleDB Toolkit |
| `pgadmin` | `dpage/pgadmin4` | Full-featured web admin / query tool |
| `pgweb` | `sosedoff/pgweb` | Lightweight web SQL client |

The results stored in this repository were produced with PostgreSQL 18.7, TimescaleDB 2.32.1 and
TimescaleDB Toolkit 1.28.0 (see the first block of `queries_spool.txt`).

## Repository layout

```
.env.example            Template of all settings (copy to .env - never commit .env)
docker-compose.yml      db + pgadmin + pgweb, everything driven by .env
initdb/10-telemetrie.sql  Creates the extension, the telemetrie hypertable, indexes, policies (first start only)
sql/import.sql          CSV import logic (used by the scripts below)
scripts/                start.sh, check-ports.sh, reload-data.sh, import-csv.sh, run-queries.sh, psql.sh
data/                   Put the telemetry CSV files here (not versioned) - see data/README.md
examples/               sample_telemetrie.csv: tiny dataset to try the stack
queries.sql             The 15 exercises (psql script)
queries_spool.txt       Output of queries.sql: SQL statements, plans, results, timings
docs/                   TimeSerie_database_exo.md: the exercise statement (converted from the course PDF)
```

## 1. Prerequisites

- Docker with Docker Compose **v2.23.1 or newer** (the pgAdmin server list uses inline `configs`).
  On Windows: Docker Desktop with WSL 2, or Docker Engine inside WSL. Run all commands from a WSL shell.
- `bash` (WSL/Linux/macOS). A local `psql` client is optional (`sudo apt install postgresql-client`).
- About 2 GB of free disk space for the full dataset (about 420 MB of CSV, about 66 MB once compressed).

## 2. Create the environment

```bash
git clone https://github.com/lanfr144/DAMAS3.git
cd DAMAS3/timesDB

cp .env.example .env        # then edit .env (at least the two CHANGE_ME passwords)
bash scripts/start.sh       # checks .env and ports, then runs: docker compose up -d --wait
```

`start.sh` refuses to start while a password is still `CHANGE_ME`, verifies the ports (section 4), stops with a
clear message if containers with the same names already exist outside this project, and finally prints the URLs.
The first start initialises the database (extension, table, hypertable, indexes, policies); later starts reuse
the data volume.

Check that everything is up:

```bash
docker compose ps
bash scripts/psql.sh -c "SELECT extname, extversion FROM pg_extension WHERE extname LIKE 'timescale%'"
```

## 3. Settings (`.env`)

`.env` is read by Docker Compose at start-up and by the helper scripts. It is excluded from git; only
`.env.example` is versioned. Values containing spaces must be quoted.

| Variable | Default | Description |
|----------|---------|-------------|
| `COMPOSE_PROJECT_NAME` | `telemetrie` | Compose project name; prefix of the containers (`telemetrie_db`, `telemetrie_pgadmin`, `telemetrie_pgweb`) and of the volumes (`telemetrie_pgdata`, `telemetrie_pgadmin_data`). |
| `TZ` | `Europe/Luxembourg` | Time zone of the containers and of the database sessions (`PGTZ`). It decides how `timestamptz` values are displayed (`+01` / `+02` in the results). |
| `BIND_ADDRESS` | `127.0.0.1` | Host address the three ports are published on. `127.0.0.1` = this machine only; `0.0.0.0` = whole network (then use strong passwords). |
| `TIMESCALEDB_IMAGE` | `timescale/timescaledb-ha:pg18` | Database image. Pin an exact tag for reproducible installs. |
| `PGADMIN_IMAGE` | `dpage/pgadmin4:latest` | pgAdmin image. |
| `PGWEB_IMAGE` | `sosedoff/pgweb:latest` | pgweb image. |
| `POSTGRES_PORT` | `15432` | Host port of PostgreSQL (container port 5432). |
| `PGADMIN_PORT` | `15050` | Host port of pgAdmin (container port 80). |
| `PGWEB_PORT` | `18081` | Host port of pgweb (container port 8081). |
| `POSTGRES_USER` | `telemetrie` | Database superuser created at first start. |
| `POSTGRES_PASSWORD` | `CHANGE_ME` | Its password. Use only URL-safe characters (letters, digits, `- _ .`): pgweb receives it inside a connection URL. |
| `POSTGRES_DB` | `telemetrie` | Database name. |
| `PGADMIN_DEFAULT_EMAIL` | `admin@example.com` | pgAdmin login (must look like a valid e-mail address). |
| `PGADMIN_DEFAULT_PASSWORD` | `CHANGE_ME` | pgAdmin password. |
| `TELEMETRIE_CHUNK_INTERVAL` | `"7 days"` | Chunk (partition) size of the `telemetrie` hypertable. |
| `TELEMETRIE_COMPRESS_AFTER` | `"30 days"` | Columnstore (compression) policy: chunks older than this are compressed. Empty = no policy. |
| `TELEMETRIE_RETENTION` | *(empty)* | Retention policy: chunks older than this are **dropped**. Empty = keep everything. |

> The three `TELEMETRIE_*` settings are applied **only when the database is first created**
> (`initdb/10-telemetrie.sql`). To change them later, use SQL (`set_chunk_time_interval`, `add_columnstore_policy`,
> `add_retention_policy`) or recreate the volume (`docker compose down -v`, which deletes all data).
> Do not set a short retention with the exercise data: it spans 2026-02-25 to 2026-11-06 and would be deleted.

Exercise 10 sets the chunk interval (variable `ex10_chunk_interval`, default `7 days`) and replaces the compression
policy by a 7-day one (see below); that is done by `queries.sql`, not by `.env`.

## 4. Ports

The default ports of the three services **and the two following ones** must not be used, to avoid clashing with
other local instances: PostgreSQL 5432-5434, pgAdmin 80-82 and 5050-5052, pgweb 8081-8083.
`scripts/check-ports.sh` (run by `start.sh`) verifies that each configured port is a valid number, outside those
ranges, distinct from the others and really free - in WSL, on the Windows side (via `powershell.exe`) and among
running Docker containers - and suggests a free port otherwise.

| Service | URL / connection with the default `.env` |
|---------|------------------------------------------|
| PostgreSQL | `127.0.0.1:15432` |
| pgAdmin | http://127.0.0.1:15050 |
| pgweb | http://127.0.0.1:18081 |

Any standard PostgreSQL tool works, e.g. `psql -h 127.0.0.1 -p 15432 -U telemetrie -d telemetrie`.

## 5. The `telemetrie` table

```sql
CREATE TABLE telemetrie (
    id           uuid             NOT NULL DEFAULT uuidv7(),   -- UUID7 (native in PostgreSQL 18)
    time         timestamptz      NOT NULL,                    -- time with time zone
    device       uuid,                                          -- UUID7, nullable
    value        double precision NOT NULL,
    datasource   text             NOT NULL,
    state        text             NOT NULL,
    manufacturer text             NOT NULL,
    model        text             NOT NULL,
    serial       text             NOT NULL,
    PRIMARY KEY (id, time)                                     -- must contain the partitioning column
);
SELECT create_hypertable('telemetrie', by_range('time', INTERVAL '7 days'));
```

Plus two secondary indexes, `(device, time DESC)` and `(datasource, time DESC)`, and the optional compression and
retention policies of section 3. The full definition is in `initdb/10-telemetrie.sql`.

## 6. Load the data

1. Copy the CSV files into `data/` (they are not in git, see `data/README.md`). Header, in lowercase:
   `id,time,device,value,datasource,state,manufacturer,model,serial`.
   (A header with capitals and `SerialNumber` instead of `serial` is also accepted and normalised.)
2. Load them:

```bash
bash scripts/reload-data.sh          # empties telemetrie, then loads every data/*.csv in ONE transaction
bash scripts/reload-data.sh -y       # same, without the confirmation prompt
bash scripts/reload-data.sh --append # add without emptying (rows without an id would be duplicated)
bash scripts/import-csv.sh examples/sample_telemetrie.csv   # one single file
```

- The CSV files are read on the host and streamed into the container: no volume mount is needed.
- Loading is all-or-nothing: one invalid line cancels the whole load, and the headers of every file are checked
  before anything is modified.
- `id` empty -> a UUIDv7 is generated; `device` empty -> `NULL`; duplicates of `(id, time)` are ignored.
- The full dataset is 12 files x 229,185 rows = **2,750,220 rows** (one per `datasource`); loading takes a few minutes.

## 7. Run the exercises

`queries.sql` contains the 15 exercises. For each query it prints: the exercise statement, the SQL, the execution
plan with timings (`EXPLAIN (ANALYZE, BUFFERS)`), and the result limited to 25 rows. Run it **after the data is
loaded**.

| # | Topic |
|---|-------|
| 1 | List of datasources |
| 2 | Latest entry (global and per sensor) |
| 3 | Daily average for all sensors |
| 4 | Gaps in the measurements (> 5 min without data) |
| 5 | States different from 0 or NULL |
| 6 | Hourly average / min / max for one sensor (`cpu_percent`) |
| 7 | Number of partitions (chunks) |
| 8 | Number of partitions between two dates |
| 9 | Current compression state |
| 10 | Compression of data older than 7 days (chunk size consideration) |
| 11 | Hypertable metadata and sizes |
| 12 | Outage of 2026-07-08: gapfill, LOCF, interpolation |
| 13 | `first` / `last` and `histogram` |
| 14 | Toolkit statistics: `stats_agg`, rolling window, percentiles, time-weighted average |
| 15 | Toolkit time series: candlestick (OHLC), `lttb` downsampling, `heartbeat_agg`, `state_agg` |

Exercises 1-10 are the numbered exercises of the statement; 11-15 implement the example queries of the exercise statement (`docs/TimeSerie_database_exo.md`).

### Option A - psql inside the container (recommended, produces the spool)

```bash
docker compose exec -T db sh -c 'mkdir -p /tmp/run && cd /tmp/run && psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f -' < queries.sql > queries_spool.txt
```

`queries.sql` is fed to `psql` through standard input (`-f -`), so it does not have to be mounted in the container.
The script switches `ECHO queries` on around every real statement; psql writes that echo, the plans, the results
and the timings on standard output, which the final `> queries_spool.txt` captures. Errors stay on the screen and
stop the script (`ON_ERROR_STOP`). The `mkdir/cd /tmp/run` part only provides a scratch directory.

### Option B - psql on the host

```bash
bash scripts/run-queries.sh              # uses the local psql if present, else the container; writes queries_spool.txt
bash scripts/run-queries.sh --docker     # force the container
# or by hand:
psql -h 127.0.0.1 -p 15432 -U telemetrie -d telemetrie -f queries.sql > queries_spool.txt
```

For an interactive session: `bash scripts/psql.sh`.

### Option C - pgweb (http://127.0.0.1:18081)

pgweb is already connected to the database. It runs **one SQL statement at a time** and does not understand psql
meta-commands (`\set`, `\pset`, `\qecho`, `\gset`, `\timing`), so it cannot execute `queries.sql` as a whole:
copy the statement of the exercise you want (the one after `EXPLAIN (ANALYZE, BUFFERS)` or after
`RESULT (max 25 rows):`) into the query box and run it. To see a plan, prefix it with `EXPLAIN (ANALYZE, BUFFERS)`
(pgweb also has Explain/Analyze buttons). Results can be exported as CSV.
Exercises 14-15 need the Toolkit extension once: `CREATE EXTENSION IF NOT EXISTS timescaledb_toolkit;`.

### Option D - pgAdmin (http://127.0.0.1:15050)

1. Log in with `PGADMIN_DEFAULT_EMAIL` / `PGADMIN_DEFAULT_PASSWORD`.
2. Open **Servers -> Telemetrie (TimescaleDB-HA PG18)** (pre-registered at the first start) and enter
   `POSTGRES_PASSWORD` when asked.
3. Select the database, open **Tools -> Query Tool**, paste a statement and run it (F5). The *Explain Analyze*
   button shows the plan graphically. As with pgweb, psql meta-commands are not supported: run the statements
   one by one rather than the whole file.

If pgAdmin was started before and its volume already exists, the pre-registered server is not re-imported:
register it manually (host `db`, port `5432`) or remove the `pgadmin_data` volume.

### Notes on the results

- Exercise 5 returns no row: every `state` in the data is `'0'`.
- Parameters at the top of `queries.sql`: `ex9_chunk_interval` (state restored before exercise 9, default `'7 days'`,
  same as `TELEMETRIE_CHUNK_INTERVAL`) and `ex10_chunk_interval` (default `'7 days'`, the value of the course;
  use `'1 day'` for smaller chunks). Only new chunks are affected by `set_chunk_time_interval`.
- Exercise 10 sets the compression policy to 7 days and compresses the existing chunks older than 7 days.
  A chunk is only compressed once its *end* is older than the threshold: 7-day chunks with a 7-day policy wait up
  to 14 days, 1-day chunks up to 8 days.
- The script is repeatable: before exercise 9 a preparation step removes the policy, decompresses all chunks and
  restores `ex9_chunk_interval`, so exercise 9 always shows the uncompressed state (this step can take a few
  minutes). If you reload the CSV data after a run with `'1 day'`, the chunk layout (exercises 7 and 8) changes.

## 8. Everyday commands

```bash
docker compose ps                  # status
docker compose logs -f db          # database logs
docker compose stop                # stop, keep data
bash scripts/start.sh              # (re)start with checks
docker compose down                # remove containers, keep volumes (data)
docker compose down -v             # remove containers AND data (database starts empty next time)
```

## 9. Troubleshooting

| Symptom | Cause / fix |
|---------|-------------|
| `Conflict. The container name "/telemetrie_pgweb" is already in use` | Leftover containers from another attempt. `docker ps -a --filter name=telemetrie_`, then `docker rm -f telemetrie_pgweb telemetrie_pgadmin` (volumes are kept). `start.sh` detects this case. |
| `[ERREUR] POSTGRES_PORT=...` from `check-ports.sh` | Port in a forbidden range or already used: use the suggested one in `.env`. |
| `remplacez les mots de passe CHANGE_ME` | Edit the passwords in `.env`. |
| `ERREUR : en-tête invalide dans data/...csv` | The CSV header does not match section 6. |
| pgweb cannot connect | The password contains characters that are not URL-safe: change `POSTGRES_PASSWORD` (needs a new data volume or `ALTER USER`). |
| `.env` changes seem ignored | Re-run `docker compose up -d` (or `bash scripts/start.sh`) so containers are recreated. `TELEMETRIE_*` only count at first initialisation. |
| `"configs.content" is not supported` / unknown field | Docker Compose is older than v2.23.1: update Docker. |

## 10. Security and data notes

- `.env` (passwords) is **not** versioned; neither are the real telemetry CSV files nor binary documents (PDF, Word): statements are converted to
  Markdown in `docs/` (see `.gitignore`).
- By default the services only listen on `127.0.0.1`.
- `queries_spool.txt` contains real sample values (device ids, manufacturer, serial) from the
  dataset. Keep the repository private if that data must not be published.

## 11. Licence

MIT, voir [../LICENSE](../LICENSE). L'énoncé converti dans `docs/` appartient au cours.
`docs/brouillon_requetes.sql` rassemble mes premières notes de requêtes, avant `queries.sql`.
