#!/usr/bin/env bash
# Démarre la stack après contrôle du .env et des ports.   Usage : ./scripts/start.sh
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT"

if [ ! -f .env ]; then
  cp .env.example .env
  echo ".env créé depuis .env.example."
  echo "Éditez-le (mots de passe, ports, fuseau horaire) puis relancez ./scripts/start.sh"
  exit 1
fi

if tr -d '\r' < .env | grep -Eq '^(POSTGRES_PASSWORD|PGADMIN_DEFAULT_PASSWORD)=.*CHANGE_ME'; then
  echo "ERREUR : remplacez les mots de passe CHANGE_ME dans .env avant de démarrer." >&2
  exit 1
fi

bash scripts/check-ports.sh .env

# Conteneurs portant déjà nos noms mais n'appartenant pas à ce projet compose (reste d'un autre essai) :
# docker compose refuserait de les créer ("container name already in use").
project="$(env_get .env COMPOSE_PROJECT_NAME telemetrie)"
foreign=()
for svc in db pgadmin pgweb; do
  info="$(docker ps -a --filter "name=^/${project}_${svc}\$" \
          --format '{{.Label "com.docker.compose.project"}}|{{.Label "com.docker.compose.service"}}' 2>/dev/null || true)"
  [ -z "$info" ] && continue
  [ "$info" = "${project}|${svc}" ] || foreign+=("${project}_${svc}")
done
if (( ${#foreign[@]} > 0 )); then
  echo "ERREUR : des conteneurs existent déjà sous nos noms mais hors de ce projet compose : ${foreign[*]}" >&2
  echo "  Détail : docker ps -a --filter name=${project}_" >&2
  echo "  Si ce sont de vieux conteneurs inutiles : docker rm -f ${foreign[*]}" >&2
  echo "  (les volumes de données ne sont pas supprimés par cette commande)" >&2
  exit 1
fi

docker compose --env-file .env up -d --wait

bind="$(env_get .env BIND_ADDRESS 127.0.0.1)"; [ "$bind" = "0.0.0.0" ] && bind="localhost"
echo
echo "Stack prête :"
echo "  PostgreSQL : $bind:$(env_get .env POSTGRES_PORT)  (base $(env_get .env POSTGRES_DB), utilisateur $(env_get .env POSTGRES_USER))"
echo "  pgAdmin    : http://$bind:$(env_get .env PGADMIN_PORT)"
echo "  pgweb      : http://$bind:$(env_get .env PGWEB_PORT)"
