#!/usr/bin/env bash
# Exécute un fichier SQL et écrit TOUT dans le spool : instructions SQL (\set ECHO queries), résultats, durées.
# Usage : bash scripts/run-queries.sh [--docker] [fichier.sql] [spool.txt]      (défauts : queries.sql queries_spool.txt)
#   Le client psql de la machine est utilisé s'il existe ; sinon (ou avec --docker) psql du conteneur db.
#   psql envoie l'écho des instructions sur la sortie standard : le spool est donc cette sortie standard.
#   Les erreurs (stderr) restent affichées à l'écran.
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT"

use_docker=0
args=()
for a in "$@"; do
  case "$a" in
    --docker) use_docker=1 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) args+=("$a") ;;
  esac
done
sql="${args[0]:-queries.sql}"
spool="${args[1]:-queries_spool.txt}"

[ -f "$sql" ] || { echo "ERREUR : $sql introuvable." >&2; exit 1; }
[ -f .env ]   || { echo "ERREUR : .env absent (voir .env.example)." >&2; exit 1; }

if (( ! use_docker )) && command -v psql >/dev/null 2>&1; then
  host="$(env_get .env BIND_ADDRESS 127.0.0.1)"; [ "$host" = "0.0.0.0" ] && host="127.0.0.1"
  echo "psql local -> $host:$(env_get .env POSTGRES_PORT) ; spool : $spool"
  PGPASSWORD="$(env_get .env POSTGRES_PASSWORD)" psql -X -h "$host" -p "$(env_get .env POSTGRES_PORT)" \
    -U "$(env_get .env POSTGRES_USER)" -d "$(env_get .env POSTGRES_DB)" -f "$sql" > "$spool"
else
  echo "psql du conteneur db ; spool : $spool"
  docker compose --env-file .env exec -T db \
    sh -c 'psql -X -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f -' < "$sql" > "$spool"
fi
echo "Terminé : $(wc -l < "$spool") lignes dans $spool"
