#!/usr/bin/env bash
# Ouvre psql dans le conteneur (ou exécute : ./scripts/psql.sh -c "SELECT count(*) FROM telemetrie").
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT"
exec docker compose --env-file .env exec db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" "$@"' sh "$@"
