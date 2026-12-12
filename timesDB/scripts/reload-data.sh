#!/usr/bin/env bash
# Recharge TOUS les fichiers data/*.csv dans telemetrie, en une seule transaction (tout ou rien).
# Par défaut la table est d'abord vidée (rechargement complet). Les CSV sont lus par ordre alphabétique.
# Usage : bash scripts/reload-data.sh [-y|--yes] [--append]
#   -y, --yes   ne pas demander de confirmation
#   --append    ne pas vider la table, ajouter seulement (les lignes sans id seront dupliquées si déjà chargées)
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT"

append=0; yes=0
for a in "$@"; do
  case "$a" in
    --append) append=1 ;;
    -y|--yes) yes=1 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) echo "Option inconnue : $a" >&2; exit 1 ;;
  esac
done

[ -f .env ] || { echo "ERREUR : .env absent (voir .env.example)." >&2; exit 1; }

shopt -s nullglob
files=(data/*.csv)
(( ${#files[@]} > 0 )) || { echo "ERREUR : aucun fichier CSV dans data/." >&2; exit 1; }

# Contrôle des en-têtes avant toute modification (casse indifférente, SerialNumber accepté pour serial)
ok=1
for f in "${files[@]}"; do csv_check "$f" || ok=0; done
(( ok )) || exit 1

db_psql() { docker compose --env-file .env exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 "$@"' sh "$@"; }

# Un seul flux : l'en-tête canonique, puis les lignes de chaque fichier
stream() {
  echo "$CSV_HEADER"
  for f in "${files[@]}"; do csv_body "$f"; done
}

before="$(db_psql -Atc 'SELECT count(*) FROM telemetrie' </dev/null)"
echo "Fichiers (${#files[@]}) :"; printf '  %s\n' "${files[@]}"
if (( append )); then
  echo "Mode ajout : la table telemetrie ($before lignes) est conservée."
else
  echo "La table telemetrie ($before lignes) sera VIDÉE puis rechargée."
fi
if (( ! yes )); then
  read -r -p "Continuer ? [o/N] " rep || rep=""
  [[ "$rep" =~ ^[oOyY]$ ]] || { echo "Annulé."; exit 1; }
fi

start=$SECONDS
args=(-f /sql/import.sql)
(( append )) || args+=(-v reload=1)
stream | db_psql "${args[@]}"

after="$(db_psql -Atc 'SELECT count(*) FROM telemetrie' </dev/null)"
echo "Terminé : $before -> $after lignes en $((SECONDS - start)) s."
