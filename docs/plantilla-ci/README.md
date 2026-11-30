# Plantilla de CI por pull request

Pipeline y Dockerfile para un servicio Go de trip-forge. Los adoptan `trip-forge-crud` (tarea J-10) y
`trip-forge-mid` (tarea Y-12) copiando los archivos. El enunciado exige que todo corra en pull requests,
sin `push`: pruebas, contrato e imagen al abrir o actualizar el PR; publicación al fusionar.

## Qué hace cada job

| Job | Cuándo | Qué hace |
| --- | --- | --- |
| `verify` | PR abierto, actualizado o reabierto | `gofmt`, `go mod verify`, validación del contrato OpenAPI, `go vet`, `go test -race` con Mongo 8 y `go build` |
| `image` | después de `verify` | Construye la imagen con el Dockerfile, sin publicarla |
| `publish` | PR cerrado con `merged == true` | Construye desde `merge_commit_sha` y publica en GHCR con la etiqueta del commit y `main` |

`publish` usa `merge_commit_sha` porque en un PR fusionado es el commit que quedó en `main`: se publica
exactamente lo fusionado y no lo que había en la rama del PR. Si el PR se cierra sin fusionar, `publish` no corre.

## Cómo adoptarla en un repo

1. Copiar `ci.yml` a `.github/workflows/ci.yml` y cambiar la variable `CONTRATO` por la ruta del
   OpenAPI del servicio (por ejemplo `api/rutas-crud.openapi.yaml`).
2. Copiar `Dockerfile` y `.dockerignore` a la raíz y cambiar `./cmd/servicio` por la carpeta del `main`
   (por ejemplo `./cmd/rutas-crud`).
3. Las pruebas de integración leen `MONGODB_TEST_URI`; si el repo usa otro nombre de variable, cambiarlo
   en el bloque `env` del job `verify`.
4. La imagen queda en `ghcr.io/<organización>/<repo>` en minúsculas, por ejemplo
   `ghcr.io/subete-ud/trip-forge-crud:main`, que es la que usa el `compose.yaml` de infra (K-03).
5. Después de que corra un PR en el repo, `verify` se agrega como check requerido de `main` (K-06).

## Qué no incluye todavía

El despliegue y la prueba de humo con `curl` a `/health` esperan a que el clúster elija plataforma (K-07).
Mientras tanto la integración de punta a punta corre en local con `compose.yaml` y los scripts de `e2e/`.

## Cómo se comprobó

- `actionlint` sin errores sobre `ci.yml`.
- Los pasos de `verify` corridos contra el código de referencia (`trip-forge` en `2cbae04`) con un Mongo 8 local.
- El Dockerfile construido contra ese mismo código: corre como `nonroot` y escucha en `:8080`.
