# Mantenimiento de datos

Tareas de `Maintenance` (pestaña del Centro de control, `app/controllers/administration/CLAUDE.md`).

**Mantenimiento de datos** (`Maintenance`, pestaña del Centro de control,
Fernando 2026-11-15; **solo el usuario con id 1**, como el respaldo:
`MaintenancePolicy`): tareas para que las cifras cuadren, cada una
una clase en `app/models/maintenance/` (`key`, `tier`, `area`, `param`;
textos en `maintenance.tasks.<slug>` de `es.yml`) y la misma lista en
`lib/tasks/maintenance.rake` (un spec revisa que coincidan), para correrlas
también desde la Shell de Render. Tres tipos: **revisan** (`:check`, solo
leen: `integrity:check` las corre todas y además facturas, carreros y
lotes; `integrity:inventory`, `:shipments`,
`:shipment_expense_candidates`, `:sales`, `:money`, `:cash_counts`,
`:expenses`),
**completan con regla clara** (`:fill`: `purchases:assign_single_farm`,
`farms:plots_from_lots`, `sales:recalculate`) y
**necesitan decisión del cliente** (`:decision`: `batches:backfill`, lotes
aproximados para salidas pasadas con las facturas y los procesos
terminados de hasta el día de la salida, lo más viejo primero, hasta su
báscula local; **solo a las salidas que se llenan completas** (Fernando,
2026-11-16: un lote a medias dejaría el resto de su café en el inventario),
las demás se quedan sin lote; la merma de esas salidas no es real). Las que cambian datos: **vista previa
primero**; se aplican solo desde esa vista previa, con la casilla «Ya
descargué el respaldo», todo o nada (transacción), auditadas por sus
modelos (en la Shell con `request_id` `maintenance-…`) y con **«Deshacer»**
(`.revert!`, lo que nadie volvió a cambiar). En la Shell: sin `CONFIRM=1`
no cambia nada; `bin/rails maintenance:runs` y
`"maintenance:revert[ID]"`. Cada corrida queda en `MaintenanceRun` (lo que
encontró, lo que cambió, quién; la consola sin usuario). Se corren dentro
de la solicitud (hoy tardan menos de 1 s). Correr `batches:backfill` y
`purchases:assign_single_farm` en producción espera la aprobación del
cliente.
