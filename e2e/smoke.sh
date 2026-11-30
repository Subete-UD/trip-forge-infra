#!/usr/bin/env bash
# Prueba de humo: ¿los dos servicios están arriba y el CRUD responde con datos?
#   e2e/smoke.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source ./comun.sh

paso "CRUD /health"
llamar GET "$CRUD_URL/health"
verificar "responde 200" 200 "$ESTADO"
verificar "estado ok" ok "$(jq -r '.status' <<<"$CUERPO")"

paso "MID /health"
llamar GET "$MID_URL/health"
verificar "responde 200" 200 "$ESTADO"
verificar "estado ok" ok "$(jq -r '.status' <<<"$CUERPO")"

paso "CRUD GET /rutas"
llamar GET "$CRUD_URL/rutas?limit=1"
verificar "responde 200" 200 "$ESTADO"
verificar "devuelve una lista de rutas" array "$(jq -r '.items | type' <<<"$CUERPO")"

terminar
