#!/usr/bin/env bash
# Despliegue local: levanta mongo, el CRUD, el MID y el stub de reputación con compose y hace la
# prueba de humo, un GET a /health de cada servicio. Si alguno no responde, sale con error.
# Es el equivalente local del despliegue + humo que irá en el pipeline cuando haya clúster (K-07).
#   scripts/desplegar-local.sh
#   SIN_PULL=1 scripts/desplegar-local.sh     # no descarga imágenes (usa CRUD_IMAGE y MID_IMAGE locales)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

CRUD_URL="${CRUD_URL:-http://127.0.0.1:8081}"
MID_URL="${MID_URL:-http://127.0.0.1:8082}"
INTENTOS="${INTENTOS:-30}"

if [ -z "${SIN_PULL:-}" ]; then
  docker compose pull rutas-crud rutas-mid
fi
docker compose up -d

humo() {
  local nombre="$1" url="$2"
  for _ in $(seq 1 "$INTENTOS"); do
    if curl -fsS --max-time 3 "$url/health" >/dev/null 2>&1; then
      echo "ok   $nombre responde en $url/health"
      return 0
    fi
    sleep 2
  done
  echo "FALLA $nombre no respondió en $url/health tras $INTENTOS intentos" >&2
  return 1
}

fallo=0
humo "rutas-crud" "$CRUD_URL" || fallo=1
humo "rutas-mid" "$MID_URL" || fallo=1
exit "$fallo"
