#!/usr/bin/env bash
# Pasos de la demostración del enunciado (sección 9) que tocan al grupo A, sin gateway ni otros grupos:
# Reservas se simula con PATCH directo al CRUD y reputación con el stub de este compose.
# Necesita la semilla cargada: docker compose --profile herramientas run --rm seed
#   e2e/demo.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source ./comun.sh

# Corredor Chapinero -> Universidad de la semilla (consultaDemo en cmd/seed). La ventana de salida
# es ancha: la semilla fecha sus rutas desde el día en que se ejecuta.
ORIGEN="origenLat=4.6486&origenLng=-74.0645"
DESTINO="destinoLat=4.7012&destinoLng=-74.0415"
DESDE=$(date -u -d '-1 day' +%Y-%m-%dT%H:%M:%SZ)
HASTA=$(date -u -d '+30 days' +%Y-%m-%dT%H:%M:%SZ)
BUSQUEDA="$MID_URL/rutas/compatibles?$ORIGEN&$DESTINO&desde=$DESDE&hasta=$HASTA"

paso "R-HU4 y R-HU5: rutas compatibles, ordenadas y sin conductores en observación"
llamar GET "$BUSQUEDA"
verificar "responde 200" 200 "$ESTADO"
verificar "hay al menos una ruta" true "$(jq '.items | length > 0' <<<"$CUERPO")"
verificar "ordenadas de menor a mayor puntaje" true \
  "$(jq '[.items[].puntaje] as $p | $p == ($p | sort)' <<<"$CUERPO")"
verificar "ningún conductor en_observacion" 0 \
  "$(jq '[.items[] | select(.insignia == "en_observacion")] | length' <<<"$CUERPO")"
# ruta-0005 va en sentido contrario y ruta-0006 arranca lejos del origen: la búsqueda las descarta.
verificar "no aparece la ruta en sentido contrario (ruta-0005)" 0 \
  "$(jq '[.items[] | select(.ruta.id == "ruta-0005")] | length' <<<"$CUERPO")"
verificar "no aparece la ruta que arranca lejos (ruta-0006)" 0 \
  "$(jq '[.items[] | select(.ruta.id == "ruta-0006")] | length' <<<"$CUERPO")"

paso "R-HU2: un cupo baja en uno y vuelve al cancelar"
RUTA="ruta-0001"
llamar GET "$CRUD_URL/rutas/$RUTA"
verificar "la ruta existe" 200 "$ESTADO"
ANTES=$(jq '.cuposDisponibles' <<<"$CUERPO")

# Reservas descuenta un cupo con delta -1; aquí se simula con el PATCH directo.
llamar PATCH "$CRUD_URL/rutas/$RUTA/cupos" '{"delta": -1}'
verificar "descontar un cupo responde 200" 200 "$ESTADO"
verificar "los cupos bajan en uno" "$((ANTES - 1))" "$(jq '.cuposDisponibles' <<<"$CUERPO")"

# Cancelar devuelve el cupo con delta +1 y deja la semilla como estaba.
llamar PATCH "$CRUD_URL/rutas/$RUTA/cupos" '{"delta": 1}'
verificar "devolver el cupo responde 200" 200 "$ESTADO"
verificar "los cupos vuelven al valor inicial" "$ANTES" "$(jq '.cuposDisponibles' <<<"$CUERPO")"

paso "Ruta inexistente: 404"
llamar PATCH "$CRUD_URL/rutas/ruta-9999/cupos" '{"delta": -1}'
verificar "responde 404" 404 "$ESTADO"
verificar "código de error no_encontrada" no_encontrada "$(jq -r '.codigo' <<<"$CUERPO")"

paso "Ruta llena: 409 sin_cupos"
# ruta-0007 es la ruta llena de la semilla (0 cupos disponibles).
llamar PATCH "$CRUD_URL/rutas/ruta-0007/cupos" '{"delta": -1}'
verificar "responde 409" 409 "$ESTADO"
verificar "código de error sin_cupos" sin_cupos "$(jq -r '.codigo' <<<"$CUERPO")"

paso "R-HU6: panel del conductor con ocupación, puntaje e insignia"
llamar GET "$MID_URL/conductores/usr-01/panel"
verificar "responde 200" 200 "$ESTADO"
verificar "trae el puntaje" true "$(jq '.puntaje | type == "number"' <<<"$CUERPO")"
verificar "trae la insignia" true "$(jq '.insignia | type == "string"' <<<"$CUERPO")"
verificar "lista sus rutas" true "$(jq '.rutas | length > 0' <<<"$CUERPO")"
verificar "cada ruta trae su ocupación" true "$(jq '[.rutas[] | has("ocupados")] | all' <<<"$CUERPO")"

paso "Panel de un perfil que no existe: 404"
llamar GET "$MID_URL/conductores/usr-99/panel"
verificar "responde 404" 404 "$ESTADO"

paso "Reputación caída: la búsqueda responde 503, no un ranking incompleto"
if [ -n "${SIN_DOCKER:-}" ]; then
  echo "  se omite (SIN_DOCKER definido): no se puede detener el stub"
else
  RAIZ="$(cd .. && pwd)"
  compose() { docker compose -f "$RAIZ/compose.yaml" "$@"; }
  # Pase lo que pase, el stub vuelve a quedar encendido para no dejar el entorno roto.
  trap 'compose start reputacion-stub >/dev/null 2>&1 || true' EXIT
  compose stop reputacion-stub >/dev/null
  llamar GET "$BUSQUEDA"
  verificar "responde 503" 503 "$ESTADO"
  verificar "código dependencia_no_disponible" dependencia_no_disponible "$(jq -r '.codigo' <<<"$CUERPO")"
  compose start reputacion-stub >/dev/null
  # El stub tarda un instante en volver: se espera a que la búsqueda recupere el 200.
  for _ in $(seq 1 15); do
    llamar GET "$BUSQUEDA"
    [ "$ESTADO" = "200" ] && break
    sleep 1
  done
  verificar "al volver reputación la búsqueda responde 200" 200 "$ESTADO"
fi

terminar
