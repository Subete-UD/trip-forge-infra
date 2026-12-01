#!/usr/bin/env bash
# Funciones compartidas por los scripts e2e. Se usa con `source`, no se ejecuta solo.
# Solo necesita bash, curl y jq. Las URLs se pueden cambiar con variables de entorno.

CRUD_URL="${CRUD_URL:-http://127.0.0.1:8081}"
MID_URL="${MID_URL:-http://127.0.0.1:8082}"

# Si el gateway exige la cabecera secreta, se envía; con GATEWAY_SECRET vacío no se manda nada.
CABECERA_SECRETA=()
if [ -n "${GATEWAY_SECRET:-}" ]; then
  CABECERA_SECRETA=(-H "X-Gateway-Secret: ${GATEWAY_SECRET}")
fi

FALLAS=0
ESTADO=""   # código HTTP de la última llamada
CUERPO=""   # cuerpo de la última respuesta

# llamar METODO URL [JSON]: guarda el estado y el cuerpo, no falla si el servidor responde 4xx o 5xx.
llamar() {
  local metodo="$1" url="$2" cuerpo="${3:-}" respuesta
  local args=(-sS -X "$metodo" -H "Content-Type: application/json" --max-time 10)
  args+=("${CABECERA_SECRETA[@]}")
  if [ -n "$cuerpo" ]; then args+=(-d "$cuerpo"); fi
  if ! respuesta=$(curl "${args[@]}" -w $'\n%{http_code}' "$url"); then
    ESTADO="000"; CUERPO=""
    return 0
  fi
  ESTADO="${respuesta##*$'\n'}"
  CUERPO="${respuesta%$'\n'*}"
}

paso() { printf '\n== %s\n' "$*"; }

# verificar "descripción" esperado obtenido: marca ok o falla y sigue, para ver todos los problemas juntos.
verificar() {
  local descripcion="$1" esperado="$2" obtenido="$3"
  if [ "$esperado" = "$obtenido" ]; then
    printf '  ok   %s\n' "$descripcion"
  else
    printf '  FALLA %s (esperado: %s, obtenido: %s)\n' "$descripcion" "$esperado" "$obtenido"
    FALLAS=$((FALLAS + 1))
  fi
}

# terminar: sale con error si algún verificar falló.
terminar() {
  if [ "$FALLAS" -gt 0 ]; then
    printf '\n%d verificación(es) fallaron\n' "$FALLAS" >&2
    exit 1
  fi
  printf '\ntodo en orden\n'
}
