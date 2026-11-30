#!/usr/bin/env bash
# Deja los tres repos del grupo A como carpetas hermanas, que es lo que esperan
# compose.local.yaml (construye desde ../trip-forge-crud y ../trip-forge-mid) y el servicio seed.
#
#   scripts/clonar.sh            # clona por HTTPS lo que falte
#   PROTOCOLO=ssh scripts/clonar.sh   # clona por SSH
#
# No toca las carpetas que ya existen: solo clona las que faltan.
set -euo pipefail

ORG="Subete-UD"
REPOS=(trip-forge-crud trip-forge-mid trip-forge-infra)
PROTOCOLO="${PROTOCOLO:-https}"

# Carpeta que contiene a este repo: la raíz de infra está un nivel arriba de scripts/.
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE="$(dirname "$AQUI")"

url() {
  if [ "$PROTOCOLO" = "ssh" ]; then
    echo "git@github.com:$ORG/$1.git"
  else
    echo "https://github.com/$ORG/$1.git"
  fi
}

for repo in "${REPOS[@]}"; do
  destino="$BASE/$repo"
  if [ -d "$destino/.git" ]; then
    echo "ya existe: $destino"
  elif [ -e "$destino" ]; then
    echo "error: $destino existe pero no es un repositorio git" >&2
    exit 1
  else
    git clone "$(url "$repo")" "$destino"
  fi
done

echo "listo: los repos están en $BASE"
