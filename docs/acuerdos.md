# Acuerdos del clúster (grupo A con los grupos B y C)

Aquí se anota cada punto que el grupo A necesita cerrar con Pasajeros y reputación (grupo B) y Reservas
(grupo C) para la demostración conjunta. Cada acuerdo lleva la propuesta del grupo A, su estado y la fecha en
que se confirmó. **Mientras un punto diga «pendiente» no es un acuerdo: es una propuesta.** Ninguno está
confirmado todavía; no se ha hablado con los otros grupos.

Para confirmar un punto: la persona que lo confirma por el otro grupo lo dice por escrito (mensaje o issue),
y quien lo registra copia la fecha y el nombre en la fila, con un enlace si existe.

## 1. Ids de la semilla compartidos

Las rutas semilla y los conductores deben ser los mismos en los tres grupos para que la demostración encadene
(rutas del grupo A, perfiles del grupo B, reservas del grupo C).

| Qué | Propuesta del grupo A | Estado | Confirmado el | Por |
| --- | --- | --- | --- | --- |
| Ids de rutas | `ruta-0001` a `ruta-0015` (la semilla de `trip-forge-crud`, `cmd/seed`) | pendiente | | |
| Ids de conductores | `usr-01` a `usr-12` (los conductores de esas rutas) | pendiente | | |
| Perfiles que reputación debe tener | Un perfil para cada `usr-01` a `usr-12`, con al menos un conductor `en_observacion` (hoy el stub de este repo usa `usr-07` y `usr-11`) | pendiente | | |
| Pasajeros de la demostración | A definir por el grupo B: el grupo A no los usa | pendiente | | |

Lo que el grupo A ya hace por su parte: el stub `reputacion-stub/` de este repo responde `GET /perfiles/{id}/puntaje`
con esos 12 perfiles y devuelve 404 para cualquier otro id, que es el comportamiento que el MID espera.

## 2. Cabeceras y formato de error

| Qué | Propuesta del grupo A | Estado | Confirmado el | Por |
| --- | --- | --- | --- | --- |
| Secreto del gateway | Cabecera `X-Cluster-Secret`; con el valor definido, el servicio rechaza con 401 todo lo que no sea `/health` | pendiente | | |
| Identidad del usuario | Cabecera `X-Usuario-Id`; el CRUD exige que coincida con `conductorId` al editar o cerrar | pendiente | | |
| Formato de error | Cuerpo `{ "codigo": "...", "mensaje": "...", "detalle": { ... } }` en todos los errores | pendiente | | |
| Códigos que el grupo A emite | `solicitud_invalida` 400, `no_encontrada` 404, `sin_cupos` / `cupos_excedidos` / `ruta_cerrada` / `reservas_activas` 409, `no_autorizado` 403, `dependencia_no_disponible` 503 | pendiente | | |

Los nombres de las dos cabeceras hoy son provisionales en el código y en los contratos del grupo A; si el
clúster elige otros, se cambian en una variable y en el OpenAPI de cada servicio.
