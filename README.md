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
