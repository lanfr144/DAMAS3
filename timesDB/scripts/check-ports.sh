#!/usr/bin/env bash
# Vérifie les ports publiés configurés dans .env :
#   - entiers entre 1024 et 65535, distincts entre eux
#   - ni le port par défaut du service, ni défaut+1, ni défaut+2
#   - libres : ni écoutés dans WSL, ni côté Windows, ni publiés par un autre conteneur Docker
# Usage : scripts/check-ports.sh [fichier.env]      Code retour : 0 = OK, 1 = problème, 2 = .env absent
set -uo pipefail
# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

ENV_FILE="${1:-$ROOT/.env}"
[ -f "$ENV_FILE" ] || { echo "ERREUR : $ENV_FILE introuvable (copiez .env.example en .env)." >&2; exit 2; }

PROJECT="$(env_get "$ENV_FILE" COMPOSE_PROJECT_NAME telemetrie)"

NAMES=(POSTGRES_PORT PGADMIN_PORT PGWEB_PORT)
declare -A DEFAULTS=( [POSTGRES_PORT]="5432" [PGADMIN_PORT]="80 5050" [PGWEB_PORT]="8081" )
declare -A DEFAULT_VALUE=( [POSTGRES_PORT]=15432 [PGADMIN_PORT]=15050 [PGWEB_PORT]=18081 )

# --- Détection des ports occupés ----------------------------------------------------------
docker_ports() { # ports publiés par les conteneurs en cours ; arguments = filtres docker ps
  command -v docker >/dev/null 2>&1 || return 0
  docker ps "$@" --format '{{.Ports}}' 2>/dev/null | grep -oE ':[0-9]+->' | sed 's/[^0-9]//g'
}

LISTENERS="$(
  {
    if command -v ss >/dev/null 2>&1; then
      ss -H -ltn 2>/dev/null | awk '{print $4}' | sed -E 's/.*:([0-9]+)$/\1/'
    elif command -v netstat >/dev/null 2>&1; then
      netstat -ltn 2>/dev/null | awk 'NR>2 {print $4}' | sed -E 's/.*:([0-9]+)$/\1/'
    fi
    # Côté Windows (WSL -> powershell.exe), si disponible
    if command -v powershell.exe >/dev/null 2>&1; then
      powershell.exe -NoProfile -NonInteractive -Command \
        '(Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue).LocalPort | Sort-Object -Unique' 2>/dev/null | tr -d '\r'
    fi
    docker_ports
  } | grep -E '^[0-9]+$' | sort -un
)"

# Ports déjà publiés par CE projet compose (relancer la stack ne doit pas être refusé)
OWN="$(docker_ports --filter "label=com.docker.compose.project=$PROJECT" | sort -un)"

in_list() { grep -qx "$1" <<<"$2"; }

is_busy() {
  local p="$1"
  in_list "$p" "$OWN" && return 1
  in_list "$p" "$LISTENERS" && return 0
  # Sonde TCP : détecte aussi un service Windows joignable via localhost
  timeout 1 bash -c "exec 3<>/dev/tcp/127.0.0.1/$p" 2>/dev/null && return 0
  return 1
}

# port_problem PORT : affiche la raison et retourne 0 si le port est inutilisable
port_problem() {
  local p="$1" name d
  if ! [[ "$p" =~ ^[0-9]+$ ]] || (( p < 1024 || p > 65535 )); then
    echo "valeur invalide (attendu : entier 1024-65535)"; return 0
  fi
  for name in "${NAMES[@]}"; do
    for d in ${DEFAULTS[$name]}; do
      if (( p >= d && p <= d + 2 )); then
        echo "dans la plage interdite $d-$((d + 2)) (port par défaut +0/+1/+2 de ${name%_PORT})"; return 0
      fi
    done
  done
  if is_busy "$p"; then echo "déjà utilisé sur cette machine"; return 0; fi
  return 1
}

suggest() { # premier port libre >= $1 et différent de ceux déjà retenus ($2...)
  local p="$1"; shift
  while port_problem "$p" >/dev/null || [[ " $* " == *" $p "* ]]; do p=$((p + 1)); done
  echo "$p"
}

# --- Contrôle -----------------------------------------------------------------------------
rc=0
declare -A VALUES=()
for name in "${NAMES[@]}"; do
  VALUES[$name]="$(env_get "$ENV_FILE" "$name" "")"
done

echo "Vérification des ports ($ENV_FILE) :"
used_so_far=()
for name in "${NAMES[@]}"; do
  p="${VALUES[$name]}"
  if [ -z "$p" ]; then
    echo "  [ERREUR] $name : non défini"; rc=1; continue
  fi
  if reason="$(port_problem "$p")"; then
    sug="$(suggest "${DEFAULT_VALUE[$name]}" "${used_so_far[@]:-}")"
    echo "  [ERREUR] $name=$p : $reason  -> suggestion : $name=$sug"; rc=1
  elif [[ " ${used_so_far[*]:-} " == *" $p "* ]]; then
    echo "  [ERREUR] $name=$p : identique à un autre service"; rc=1
  else
    echo "  [OK]     $name=$p"
  fi
  used_so_far+=("$p")
done

exit "$rc"
