#!/usr/bin/env bash
# Fonctions communes (à "sourcer" depuis les autres scripts).

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# env_get FICHIER NOM [DEFAUT] : lit NOM=valeur dans un fichier .env (sans l'exécuter)
env_get() {
  local file="$1" name="$2" default="${3:-}" v
  v="$(tr -d '\r' < "$file" | grep -E "^[[:space:]]*${name}=" | tail -n1 \
        | sed -E "s/^[[:space:]]*${name}=//; s/^\"(.*)\"[[:space:]]*(#.*)?$/\1/; s/^'(.*)'[[:space:]]*(#.*)?$/\1/; s/[[:space:]]+#.*$//")" || true
  echo "${v:-$default}"
}

# --- CSV ---------------------------------------------------------------------------------------
# En-tête canonique attendu par sql/import.sql
CSV_HEADER="id,time,device,value,datasource,state,manufacturer,model,serial"

# csv_header_of FICHIER : en-tête normalisé (sans BOM ni CR, en minuscules, SerialNumber -> serial).
# Accepte donc "Id,Time,Device,Value,Datasource,State,Manufacturer,Model,SerialNumber".
csv_header_of() {
  head -n1 "$1" | sed '1s/^\xEF\xBB\xBF//' | tr -d '\r' | tr 'A-Z' 'a-z' \
    | sed -E 's/(^|,)(serialnumber|serial_number)(,|$)/\1serial\3/'
}

# csv_check FICHIER : retourne 0 si l'en-tête (normalisé) correspond, sinon affiche l'erreur et retourne 1
csv_check() {
  local h; h="$(csv_header_of "$1")"
  [ "$h" = "$CSV_HEADER" ] && return 0
  echo "ERREUR : en-tête invalide dans $1" >&2
  echo "  attendu : $CSV_HEADER (casse indifférente, SerialNumber accepté pour serial)" >&2
  echo "  trouvé  : $(head -n1 "$1" | sed '1s/^\xEF\xBB\xBF//' | tr -d '\r')" >&2
  return 1
}

# csv_body FICHIER : lignes de données seules, normalisées (sans BOM, fins de ligne LF - PostgreSQL refuse de
# mélanger LF et CRLF dans un même flux -, sans lignes vides, avec fin de ligne finale)
csv_body() {
  sed -e '1s/^\xEF\xBB\xBF//' -e 's/\r$//' -e '/^$/d' -e '$a\' "$1" | tail -n +2
}
