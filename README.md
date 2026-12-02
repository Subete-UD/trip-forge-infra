# subete-infra

Infraestructura local de Súbete. El clúster integra Rutas y conductores (A), Pasajeros y reputación (B) y Reservas (C) con el gateway KrakenD y el emisor JWT. El Compose base también permite ejecutar el grupo A por separado.

| Repo | Qué es | Mantiene |
| --- | --- | --- |
| [trip-forge-crud](https://github.com/Subete-UD/trip-forge-crud) | CRUD de rutas sobre MongoDB | Jhojan Aragón |
| [trip-forge-mid](https://github.com/Subete-UD/trip-forge-mid) | MID de búsqueda y panel | Yader Quiroga |
| `Subete-ServicePyC-TSNode` | APIs de perfiles, calificaciones y puntaje | Grupo B |
| `reservas-subete` | APIs de reservas y clima | Grupo C |
| `Cluster-Subete-viajes-compartidos` | Gateway, emisor de tokens y contratos del clúster | Clúster Súbete |
| `subete-infra` (este) | Compose, pruebas e2e y documentación | Kevin Tovar |

> **Estado:** en construcción. El avance está en el [tablero](https://github.com/orgs/Subete-UD/projects/2).

## Arquitectura del clúster

![Arquitectura del clúster Súbete: gateway y grupos B y C en Azure, grupo A en AWS](docs/arquitectura-subete.png)

Editable en [draw.io](docs/arquitectura-subete.drawio). Los grupos B y C y el gateway corren en Azure Container Apps; el grupo A en AWS (ECS Express Mode). Detalle de cada servicio: `docs/infraestructura.md` en [trip-forge-crud](https://github.com/Subete-UD/trip-forge-crud) y [trip-forge-mid](https://github.com/Subete-UD/trip-forge-mid).

## Pruebas con Postman

Importa `postman/subete-grupo-a.postman_collection.json` y la plantilla de entorno `postman/subete-grupo-a.postman_environment.template.json`. Completa `GATEWAY_URL` y los secretos de los clientes en tu copia local del entorno; **no subas esa copia** (el `.gitignore` ya la excluye). Corre primero la carpeta "0. Tokens".

## Arquitectura del grupo A

![Entorno local del grupo A levantado con compose](docs/arquitectura.svg)

Los servicios del grupo A siguen una arquitectura hexagonal (`domain`, `app`, `adapters`). El diagrama de cada uno está en su README.

## Levantar todo el clúster

Deja los repositorios hermanos de `subete-infra` con estos nombres: `trip-forge-crud`, `trip-forge-mid`, `Subete-ServicePyC-TSNode`, `reservas-subete` y `Cluster-Subete-viajes-compartidos`. Ejecuta los comandos desde `subete-infra` con Docker Desktop en modo Linux y Docker Compose 2.24.4 o posterior.

Para preparar `.env.cluster` desde PowerShell 7, este comando genera los valores faltantes y conserva las credenciales existentes:

```powershell
foreach ($linea in Get-Content .env.cluster.example) {
    if ($linea -notmatch '^([A-Z_]+)=$') { continue }
    $variable = $Matches[1]
    if (-not (Test-Path .env.cluster) -or
        -not (Select-String -LiteralPath .env.cluster -Pattern "^$variable=.+" -Quiet)) {
        $bytes = [System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32)
        Add-Content -LiteralPath .env.cluster -Value "$variable=$([Convert]::ToHexString($bytes).ToLowerInvariant())"
    }
}
```

```bash
docker compose --env-file .env.cluster -f compose.yaml -f compose.local.yaml up -d --build --wait
docker compose --env-file .env.cluster -f compose.yaml -f compose.local.yaml ps
```

El gateway escucha en `http://127.0.0.1:8080`. Compose construye las seis APIs y el emisor desde los repositorios locales. El servicio `gateway-config` genera la configuración y la clave de validación a partir del generador y los contratos del clúster, y termina con código 0. Los CRUD aplican sus migraciones antes de servir peticiones. MongoDB y los dos PostgreSQL guardan sus datos en volúmenes del proyecto `subete`.

| Servicios | Salud por el gateway |
| --- | --- |
| Rutas | `/rutas-crud.openapi/health`, `/rutas-mid.openapi/health` |
| Pasajeros y reputación | `/perfiles-y-calificaciones/health`, `/puntaje-y-calificaciones/health` |
| Reservas | `/reservas-crud/health`, `/reservas-mid/health` |

Para depurar desde el equipo local, estos puertos escuchan en `127.0.0.1`:

| Servicio | Puerto |
| --- | --- |
| Gateway KrakenD | 8080 |
| Emisor JWT | 4000 |
| Rutas CRUD y MID | 8081 y 8082 |
| Perfiles CRUD y MID | 3001 y 3002 |
| Reservas CRUD y MID | 3003 y 3004 |
| MongoDB | 27017 |
| PostgreSQL de Perfiles y de Reservas | 5433 y 5434 |

Las APIs y el emisor tienen `/health`. Para operaciones directas de negocio, usa el valor de `CLUSTER_SECRET` en `X-Cluster-Secret` para Rutas o en `X-Gateway-Secret` para Perfiles y Reservas. El flujo con token JWT usa el gateway.

Pide un token de demostración a `POST /token` con `grant_type=client_credentials`, `client_id=usr-01` y el valor de `DEMO_SECRET`. Usa el token como `Authorization: Bearer <token>` en las operaciones de negocio. El gateway expone los prefijos de los contratos y rutas directas como `/rutas`, `/perfiles` y `/reservas`. En Rutas, el gateway deriva `X-Usuario-Id` del sujeto del JWT.

Para cargar las 15 rutas de la demostración y detener el clúster cuando termines:

```bash
docker compose --env-file .env.cluster -f compose.yaml -f compose.local.yaml --profile herramientas run --rm seed
docker compose --env-file .env.cluster -f compose.yaml -f compose.local.yaml down
```

`ORS_API_KEY` habilita la generación automática de trazados y `OPENAI_API_KEY` habilita la moderación externa. Ambas son opcionales para el arranque y pueden definirse en `.env.cluster`.

## Despliegue independiente

Cada archivo en [`deploy/`](deploy/) despliega un servicio como proyecto Compose propio. El host de destino necesita Docker Compose y acceso al registro de imágenes. Los CRUD reciben las conexiones a MongoDB y PostgreSQL por variables de entorno y aplican las migraciones que les corresponden al arrancar.

1. Desde un equipo con los repositorios hermanos, construye las imágenes con `docker compose --env-file .env.cluster -f compose.yaml -f compose.local.yaml build`. Etiqueta y publica las imágenes con la referencia versionada que usarás en el despliegue. Rutas usa `subete/rutas-crud:local` y `subete/rutas-mid:local`. Las demás imágenes locales se llaman `subete-perfiles-crud`, `subete-perfiles-mid`, `subete-reservas-crud`, `subete-reservas-mid`, `subete-emisor` y `subete-gateway-config`.
2. Copia [`deploy/.env.deploy.example`](deploy/.env.deploy.example) como `deploy/.env.deploy.<servicio>` en el host de destino. Incluye el bloque del servicio, las variables compartidas que consume su Compose y la referencia a su imagen. Cada servicio recibe solo las variables declaradas en su archivo.
3. Con las bases de datos y los orígenes de red disponibles, despliega cada proyecto por separado. Por ejemplo, desde `subete-infra`:

```powershell
docker compose --env-file deploy/.env.deploy.rutas-crud -f deploy/compose.rutas-crud.yaml up -d --pull always
docker compose --env-file deploy/.env.deploy.gateway -f deploy/compose.gateway.yaml up -d --pull always --wait
```

El puerto publicado escucha en `127.0.0.1` por defecto para usar un proxy HTTPS en el mismo host. Configura `BIND_IP` con la IP privada correspondiente si el proxy o los consumidores llegan por otro equipo. Los seis orígenes que configuras en el gateway y `EMISOR_URL` deben responder desde el host de KrakenD. `GATEWAY_URL` debe responder desde los MID. El CRUD de Rutas llama al origen directo de `RUTAS_MID_URL` para generar trazados.

### Configuración de KrakenD por entorno

Un KrakenD por entorno enruta a las seis APIs y al emisor. Su proyecto genera `krakend.json` y `jwks.json` al arrancar usando los mismos contratos que el clúster local. Para otro entorno, cambia las URLs, las credenciales o los valores de JWT en su archivo de variables y vuelve a ejecutar el Compose del gateway. Un despliegue de una API que conserva su URL puede actualizarse por separado.

El emisor y el gateway deben coincidir en `CLUSTER_JWT`, `JWT_ISSUER`, `JWT_AUDIENCE` y `JWT_KID`. Las APIs y el gateway comparten `CLUSTER_SECRET`. El emisor registra en `CLIENTES_JSON` los IDs, secretos y alcances que usarán los MID. Agrega allí los clientes externos que deban poder pedir tokens.

## Levantar solo el grupo A

```bash
cp .env.example .env
docker compose up -d                                               # imágenes publicadas en GHCR
docker compose --profile herramientas run --rm seed                # 15 rutas de demostración
```

## Pruebas e2e del grupo A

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
