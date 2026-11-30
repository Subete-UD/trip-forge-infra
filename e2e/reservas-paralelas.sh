#!/usr/bin/env bash
# Paso 8 de la demostración: dos reservas simultáneas por el último cupo. Una debe dar 200 y la
# otra 409 sin_cupos (R-HU2). La garantía vive en el CRUD: el descuento es una sola actualización
# condicional en Mongo, así que no hay lectura y escritura separadas donde colarse.
# Una sola carrera podría ganar por suerte de orden, así que se repite RONDAS veces (5 por defecto).
# Necesita la semilla cargada. Deja la ruta con los cupos que tenía.
#   e2e/reservas-paralelas.sh
#   RONDAS=20 RUTA=ruta-0001 e2e/reservas-paralelas.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source ./comun.sh

RUTA="${RUTA:-ruta-0004}"
RONDAS="${RONDAS:-5}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# ajustar DELTA: descuenta o devuelve cupos y deja el resultado en ESTADO y CUERPO.
ajustar() { llamar PATCH "$CRUD_URL/rutas/$RUTA/cupos" "{\"delta\": $1}"; }

# cupos: cupos disponibles actuales de la ruta.
cupos() { llamar GET "$CRUD_URL/rutas/$RUTA"; jq '.cuposDisponibles' <<<"$CUERPO"; }

# pedir_cupo ARCHIVO: un descuento de uno que guarda el código HTTP y el error en ARCHIVO.
pedir_cupo() {
  local args=(-sS -X PATCH -H "Content-Type: application/json" --max-time 10 -d '{"delta": -1}')
  args+=("${CABECERA_SECRETA[@]}")
  curl "${args[@]}" -o "$1.cuerpo" -w '%{http_code}' "$CRUD_URL/rutas/$RUTA/cupos" >"$1" || echo 000 >"$1"
}

paso "Ruta $RUTA: cupos iniciales"
llamar GET "$CRUD_URL/rutas/$RUTA"
verificar "la ruta existe" 200 "$ESTADO"
INICIAL=$(jq '.cuposDisponibles' <<<"$CUERPO")
if [ "$INICIAL" -lt 1 ]; then
  echo "la ruta $RUTA no tiene cupos: carga la semilla o elige otra con RUTA=" >&2
  exit 1
fi
echo "  cupos disponibles: $INICIAL"

for ronda in $(seq 1 "$RONDAS"); do
  paso "Ronda $ronda de $RONDAS: dejar un solo cupo y pedirlo dos veces a la vez"
  ACTUAL=$(cupos)
  if [ "$ACTUAL" -ne 1 ]; then
    ajustar "$((1 - ACTUAL))"
    verificar "se deja la ruta con un cupo" 200 "$ESTADO"
  fi

  pedir_cupo "$TMP/a" &
  pedir_cupo "$TMP/b" &
  wait
  A=$(<"$TMP/a"); B=$(<"$TMP/b")
  echo "  respuesta A: $A, respuesta B: $B"
  verificar "una responde 200 y la otra 409" "200 409 " "$(printf '%s\n%s\n' "$A" "$B" | sort | tr '\n' ' ')"
  PERDEDORA="$TMP/a"; [ "$A" = "409" ] || PERDEDORA="$TMP/b"
  verificar "la perdedora trae el código sin_cupos" sin_cupos "$(jq -r '.codigo' "$PERDEDORA.cuerpo")"
  verificar "no se vendió de más: quedan 0 cupos" 0 "$(cupos)"
done

paso "Dejar los cupos como estaban"
ajustar "$((INICIAL - $(cupos)))"
verificar "se restauran los cupos de la semilla" 200 "$ESTADO"
verificar "cupos iniciales de vuelta" "$INICIAL" "$(cupos)"

terminar
