# Acuerdos del clúster

Puntos que el grupo A necesita cerrar con Pasajeros y reputación (B) y Reservas (C). Todo está **pendiente**:
son propuestas del grupo A y todavía no se habló con los otros grupos. Al confirmar un punto se escribe la fecha y quién lo confirmó.

| Tema | Propuesta del grupo A | Con | Confirmado |
| --- | --- | --- | --- |
| Ids de la semilla | Rutas `ruta-0001` a `ruta-0015` y conductores `usr-01` a `usr-12`, con un perfil de reputación para cada uno (al menos uno `en_observacion`) | B y C | pendiente |
| Cabeceras | `X-Cluster-Secret` para el secreto del gateway y `X-Usuario-Id` para la identidad (hoy provisionales) | B y C | pendiente |
| Formato de error | `{ "codigo", "mensaje", "detalle" }` en todos los errores | B y C | pendiente |
| Alcance `rutas:leer` para el MID Rutas | El enunciado no se lo da, pero el MID lo necesita para leer `GET /rutas` del CRUD por el gateway (tarea Y-10) | gateway | pendiente |
| Respuesta de reputación | `puntaje` (0 a 5) e `insignia` (`nuevo`, `confiable`, `regular`, `en_observacion`) obligatorios; perfil inexistente es 404 | B | pendiente |
| Idempotencia de cupos | El CRUD no pide clave: un reintento de Reservas descontaría dos veces. Decidir si Reservas la envía | C | pendiente |
| Devoluciones fallidas | Las reconcilia Reservas, que es quien conoce la reserva | C | pendiente |
