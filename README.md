# trip-forge-infra

Repositorio de entrada del grupo A (Súbete, Rutas y conductores). Levanta todos los servicios en local y prueba la demostración de punta a punta. El código vive en dos repositorios:

| Repo | Qué es | Mantiene |
| --- | --- | --- |
| [trip-forge-crud](https://github.com/Subete-UD/trip-forge-crud) | CRUD de rutas sobre MongoDB | Jhojan Aragón |
| [trip-forge-mid](https://github.com/Subete-UD/trip-forge-mid) | MID de búsqueda y panel | Yader Quiroga |
| trip-forge-infra (este) | Compose, pruebas e2e, documentación | Kevin Tovar |

> **Estado:** en construcción. El avance está en el [tablero](https://github.com/orgs/Subete-UD/projects/2).

## Arquitectura del entorno

![Entorno local del grupo A levantado con compose](docs/arquitectura.svg)

Cada servicio es hexagonal por dentro (`domain`, `app`, `adapters`); el diagrama de cada uno está en su README. Aquí solo se ve cómo se conectan.

## Levantar todo

```bash
cp .env.example .env
docker compose up -d                                               # imágenes publicadas en GHCR
docker compose -f compose.yaml -f compose.local.yaml up -d --build # o construidas desde ../trip-forge-*
docker compose --profile herramientas run --rm seed                # 15 rutas de demostración
```

## Pruebas e2e

```bash
e2e/smoke.sh               # /health de ambos servicios
e2e/demo.sh                # pasos de la demostración que tocan este grupo
e2e/reservas-paralelas.sh  # dos reservas por el último cupo: un 200 y un 409
```

Son scripts de `bash` y `curl` a propósito, para leerlos en un minuto.

## Entrega del curso

| Requisito del enunciado (sección 10) | Dónde está |
| --- | --- |
| CRUD y MID con contrato OpenAPI | `api/` de cada repo |
| Datos semilla coherentes | `cmd/seed` en trip-forge-crud |
| Variables de entorno y `.env.example` | cada repo |
| `/health` y rechazo sin cabecera del gateway | cada repo |
| Pruebas de las reglas del MID | trip-forge-mid |
| Pipeline por pull request | `.github/workflows` de cada repo |
| README con aportes de cada integrante | [Aportes por integrante](#aportes-por-integrante) |

## Equipo y método

Trabajamos con Scrumban en el [tablero](https://github.com/orgs/Subete-UD/projects/2): máximo dos tareas en curso por persona, revisión cruzada y un PR por tarea que cita su issue con `Closes #N`.

## Aportes por integrante

El grupo empezó con un solo repositorio, [`trip-forge`](https://github.com/Subete-UD/trip-forge), y luego se separó en tres (crud, mid e infra), que arrancaron con un solo commit: el README. El código se portó desde `trip-forge` en el commit `2cbae04`, que queda **congelado como referencia y no se borra**: ahí vive el historial anterior de Jhojan y Yader.

| Integrante | Rol | En el repo anterior (`trip-forge` hasta `2cbae04`) | En los repos nuevos |
| --- | --- | --- | --- |
| Jhojan Aragón (`Jhojan98`) | Dueño de `trip-forge-crud` | 22 commits, del 19 al 29 de noviembre: módulo Go y CI inicial, contratos OpenAPI y visor, CRUD con ajuste atómico de cupos, listado, edición, cierre y semilla, identidad del gateway, y también la búsqueda, el panel y el cliente de openrouteservice del MID | Tareas J-01 a J-10 (portar el CRUD a la estructura hexagonal) |
| Yader Quiroga (`YeyoDev99`) | Dueño de `trip-forge-mid` | 1 commit: los servicios Go con `docker compose` (PR #3). El PR #1 de tokens de servicio sigue abierto, sin fusionar | Tareas Y-01 a Y-12 (portar el MID) |
| Kevin Tovar (`kevintovar01`) | Dueño de `trip-forge-infra` y de la gobernanza | Ningún commit en el código de `2cbae04`. Abrió los PRs de CI y de guías (#24, #26, #28, #30) | Tareas K-01 a K-11. Hechas hasta ahora: workflows de gobernanza, plantilla de CI, diagramas, compose, stub de reputación y pruebas e2e. Pendientes: despliegue, acuerdos del clúster y revisión de PRs |

Los números salen del historial, no de esta tabla. Para contarlos en cualquier momento:

```bash
git -C ../trip-forge-crud shortlog -sn main
git -C ../trip-forge-mid shortlog -sn main
git -C . shortlog -sn main
```

El detalle de qué hizo cada quien está en los PRs cerrados de cada repo y en el [tablero](https://github.com/orgs/Subete-UD/projects/2).

## API de tercero: openrouteservice

El MID genera el trazado vial de una ruta con [openrouteservice](https://openrouteservice.org/) cuando el conductor publica con `generarTrazado: true` y sin dibujar el trazado. Usa `POST /v2/directions/driving-car/geojson`.

| Aspecto | Detalle |
| --- | --- |
| Por qué se eligió | El enunciado sugiere rutas y mapas para esta categoría. Directions devuelve un `LineString` GeoJSON con coordenadas `[longitud, latitud]`, el mismo formato del campo `trazado` que MongoDB indexa con `2dsphere`, así que se guarda sin convertir. Los datos son abiertos (OpenStreetMap) y tiene plan gratuito |
| Límites | Plan gratuito estándar: Directions con 2.000 solicitudes por día y 40 por minuto, según su [página de planes](https://openrouteservice.org/plans/) (consultada el 2026-11-30). Existe un plan colaborativo con más cuota para organizaciones académicas, humanitarias o sin ánimo de lucro, previa solicitud; no se usa. Si se excede, el API responde con error y, si se insiste, bloquea la clave por un tiempo |
| Costo | Gratuito en el plan estándar |
| Autenticación | Clave de API (`ORS_API_KEY`) en la cabecera `Authorization`. Solo la usa el MID; nunca se devuelve en respuestas ni se registra, y no está en el repositorio |
| Atribución | Sus [términos](https://openrouteservice.org/terms-of-service/) piden mostrar «© openrouteservice.org by HeiGIT \| Map data © OpenStreetMap contributors» y licencian los resultados con CC BY 4.0. Este sistema no dibuja mapas, así que la atribución se declara aquí. Pendiente: incluirla también en la descripción del contrato OpenAPI del MID |
| Si falla | Plazo total `ORS_TIMEOUT_MS` (4000 ms) y un único reintento ante error de red, 429 o 5xx transitorio. Los trazados válidos se guardan en caché en memoria del MID por coordenadas y perfil durante `ORS_CACHE_TTL_S` (3600 s). Sin entrada en caché, la publicación automática responde 503 y el cliente puede enviar el trazado manualmente; un trayecto inexistente responde 422 |
| Sin clave | Búsqueda y panel funcionan igual; solo la generación automática de trazados responde 503 |
| Pruebas | Usan un servidor HTTP simulado: no gastan cuota ni necesitan clave |

La configuración está en [`.env.example`](.env.example) (`ORS_URL`, `ORS_PROFILE`, `ORS_TIMEOUT_MS`, `ORS_CACHE_TTL_S`, `ORS_API_KEY`).

## Plataforma de despliegue

Todavía no hay clúster ni plataforma elegida, así que hoy el sistema corre **en local con Docker Compose** (ver [Levantar todo](#levantar-todo)); `scripts/desplegar-local.sh` lo levanta y comprueba `/health` de cada servicio. Lo que ya existe del camino a producción: cada repo publica su imagen en GitHub Container Registry cuando se fusiona un PR (plantilla en [`docs/plantilla-ci`](docs/plantilla-ci/README.md)). Falta el despliegue automático con prueba de humo a `/health` y la base MongoDB administrada: se agregan cuando el clúster elija plataforma (tarea K-07). La plataforma que se elija debe ofrecer Mongo o una API compatible que soporte el índice `2dsphere` sobre un `LineString` y la actualización condicional de cupos, y guardar `GATEWAY_SECRET` y las claves como secretos de la plataforma, no en el repositorio.

Las imágenes de GHCR son **privadas** por defecto: para descargarlas hace falta `docker login ghcr.io` con un token con permiso `read:packages`, o que alguien con permisos en la organización cambie el paquete a público.

## Dependencias

| Dependencia | Para qué |
| --- | --- |
| Go 1.27 | Lenguaje de los dos servicios |
| [chi](https://github.com/go-chi/chi) v5 | Enrutador HTTP |
| [mongo-driver](https://github.com/mongodb/mongo-go-driver) v2 | Cliente de MongoDB en el CRUD |
| MongoDB 8.0 | Base no relacional con índice geoespacial `2dsphere` sobre el trazado |
| openrouteservice | API de tercero que genera el trazado vial (ver su ficha arriba) |
| Docker y Docker Compose | Levantar el entorno completo en local |
| nginx | Doble de Pasajeros y reputación (`reputacion-stub`) |
| GitHub Actions | Pipeline por pull request: pruebas, contrato, imagen y publicación |
| GitHub Container Registry | Imágenes publicadas de crud y mid |
| swagger-cli | Validación de los contratos OpenAPI en el pipeline |
| bash, curl y jq | Scripts de `e2e/` y `scripts/` |
