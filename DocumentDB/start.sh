#!/usr/bin/env bash
# Demarre MongoDB dans Docker avec un port hote garanti libre.
# Usage : ./start.sh            -> utilise MONGO_PORT de .env, sinon prend le suivant libre
#         ./start.sh --strict   -> echoue si le port demande est deja pris
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

STRICT=0
[[ "${1:-}" == "--strict" ]] && STRICT=1

[[ -f .env ]] || { echo "Fichier .env introuvable. Copiez .env.example vers .env et renseignez les valeurs." >&2; exit 1; }
command -v docker >/dev/null || { echo "Docker introuvable." >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "Le demon Docker ne repond pas. Lancez Docker." >&2; exit 1; }

get() { grep -E "^$1=" .env | tail -n1 | cut -d= -f2- | tr -d '\r'; }

PORT="$(get MONGO_PORT)"; NAME="$(get CONTAINER_NAME)"; PASS="$(get MONGO_ROOT_PASSWORD)"
[[ -n "$PASS" && "$PASS" != CHANGE_ME* ]] || { echo "Definissez MONGO_ROOT_PASSWORD dans .env (valeur CHANGE_ME interdite)." >&2; exit 1; }

# Port libre = rien n'ecoute dessus ET aucun conteneur Docker (meme arrete) ne le publie.
# (Sous Git Bash, les plages reservees par Windows/Hyper-V ne sont pas detectees : utiliser start.ps1.)
port_free() {
  local p=$1
  if (exec 3<>"/dev/tcp/127.0.0.1/$p") 2>/dev/null; then return 1; fi
  if docker ps -a --format '{{.Ports}}' | grep -Eq "[: ]$p->"; then return 1; fi
  return 0
}

# Si NOTRE conteneur existe deja sur ce port, ce n'est pas un conflit
CUR=""
if docker ps -a --format '{{.Names}}' | grep -qx "$NAME"; then
  CUR="$(docker inspect -f '{{(index (index .HostConfig.PortBindings "27017/tcp") 0).HostPort}}' "$NAME" 2>/dev/null || true)"
fi
if [[ "$CUR" != "$PORT" ]] && ! port_free "$PORT"; then
  [[ $STRICT -eq 0 ]] || { echo "Le port $PORT est deja attribue." >&2; exit 1; }
  ORIG=$PORT
  until port_free "$PORT"; do
    PORT=$((PORT + 1))
    [[ $PORT -le 65535 ]] || { echo "Aucun port libre trouve." >&2; exit 1; }
  done
  echo "ATTENTION : port $ORIG occupe -> utilisation du port $PORT" >&2
  sed -i.bak "s/^MONGO_PORT=.*/MONGO_PORT=$PORT/" .env && rm -f .env.bak
fi

docker compose up -d --wait || { docker compose logs --tail 50; exit 1; }

echo
echo "MongoDB est healthy sur le port $PORT"
echo "URI : mongodb://$(get MONGO_ROOT_USER):<mot_de_passe>@localhost:$PORT/$(get MONGO_DB)?authSource=admin"
