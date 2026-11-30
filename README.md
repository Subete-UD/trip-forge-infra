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
| README con aportes de cada integrante | tabla de aportes (pendiente, issue del README) |

## Equipo y método

Trabajamos con Scrumban en el [tablero](https://github.com/orgs/Subete-UD/projects/2): máximo dos tareas en curso por persona, revisión cruzada y un PR por tarea que cita su issue con `Closes #N`.
