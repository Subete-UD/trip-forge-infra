#!/usr/bin/env bash
# Paso 8 de la demostración: dos reservas simultáneas por el último cupo. Una debe dar 200 y la
# otra 409 sin_cupos (R-HU2). La garantía vive en el CRUD: el descuento es una sola actualización
# condicional en Mongo, así que no hay lectura y escritura separadas donde colarse.
# Necesita la semilla cargada. Deja la ruta con los cupos que tenía.
#   e2e/reservas-paralelas.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source ./comun.sh

RUTA="${RUTA:-ruta-0004}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# ajustar DELTA: descuenta o devuelve cupos y deja el resultado en ESTADO y CUERPO.
ajustar() { llamar PATCH "$CRUD_URL/rutas/$RUTA/cupos" "{\"delta\": $1}"; }

# pedir_cupo ARCHIVO: un descuento de uno que guarda el código HTTP y el error en ARCHIVO.
pedir_cupo() {
  local args=(-sS -X PATCH -H "Content-Type: application/json" --max-time 10 -d '{"delta": -1}')
  args+=("${CABECERA_SECRETA[@]}")
  curl "${args[@]}" -o "$1.cuerpo" -w '%{http_code}' "$CRUD_URL/rutas/$RUTA/cupos" >"$1" || echo 000 >"$1"
}

paso "Dejar la ruta $RUTA con un solo cupo"
llamar GET "$CRUD_URL/rutas/$RUTA"
verificar "la ruta existe" 200 "$ESTADO"
INICIAL=$(jq '.cuposDisponibles' <<<"$CUERPO")
if [ "$INICIAL" -gt 1 ]; then
  ajustar "$((1 - INICIAL))"
  verificar "se reducen los cupos a uno" 200 "$ESTADO"
elif [ "$INICIAL" -lt 1 ]; then
  echo "la ruta $RUTA no tiene cupos: carga la semilla o elige otra con RUTA=" >&2
  exit 1
fi

paso "Dos descuentos a la vez"
pedir_cupo "$TMP/a" &
pedir_cupo "$TMP/b" &
wait
A=$(<"$TMP/a"); B=$(<"$TMP/b")
echo "  respuesta A: $A"
echo "  respuesta B: $B"
CODIGOS=$(printf '%s\n%s\n' "$A" "$B" | sort | tr '\n' ' ')
verificar "una responde 200 y la otra 409" "200 409 " "$CODIGOS"
PERDEDORA="$TMP/a"; [ "$A" = "409" ] || PERDEDORA="$TMP/b"
verificar "la perdedora trae el código sin_cupos" sin_cupos "$(jq -r '.codigo' "$PERDEDORA.cuerpo")"

paso "Dejar los cupos como estaban"
llamar GET "$CRUD_URL/rutas/$RUTA"
ACTUAL=$(jq '.cuposDisponibles' <<<"$CUERPO")
verificar "no se vendió de más: quedan 0 cupos" 0 "$ACTUAL"
ajustar "$((INICIAL - ACTUAL))"
verificar "se restauran los cupos de la semilla" 200 "$ESTADO"
verificar "cupos iniciales de vuelta" "$INICIAL" "$(jq '.cuposDisponibles' <<<"$CUERPO")"

terminar
