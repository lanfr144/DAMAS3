#!/usr/bin/env bash
# Importe UN fichier CSV dans la table telemetrie.   Usage : bash scripts/import-csv.sh data/mon_fichier.csv
# En-tête attendu (casse indifférente) : id,time,device,value,datasource,state,manufacturer,model,serial
# "SerialNumber" est accepté pour "serial". Voir sql/import.sql pour les règles de contenu.
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT"

file="${1:-}"
[ -n "$file" ] && [ -f "$file" ] || { echo "Usage : $0 fichier.csv" >&2; exit 1; }
csv_check "$file" || exit 1

{ echo "$CSV_HEADER"; csv_body "$file"; } |
  docker compose --env-file .env exec -T db \
    sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -f /sql/import.sql'
