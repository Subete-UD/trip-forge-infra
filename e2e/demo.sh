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

terminar
