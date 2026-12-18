# Modelos: entidades núcleo, auditoría y «todo debe cuadrar»

Los modelos están todos juntos en esta carpeta. Las reglas de cada módulo (ventas, compras, préstamos…) están en `app/controllers/<módulo>/CLAUDE.md`: léelo antes de tocar un modelo de ese módulo. Permisos: `app/policies/CLAUDE.md`.

## Entidades núcleo

`Person` guarda identidad y contacto una sola vez. `Client` y `Collaborator` son
roles encima de `Person`, en tablas separadas, para que una misma persona pueda
ser ambas cosas a la vez y para que cada rol crezca con sus propios campos
cuando su módulo lo pida.

`User` (quien inicia sesión) es **una entidad aparte** de `Person`. No hay
relación entre ambas.

Campos de `Person` [CONFIRMADO]: `first_names` (Nombres), `last_names`
(Apellidos), `dni`, `rtn`, `phone`, `email`, `zone` (Zona), dirección
(`HasAddress`, con ubicación opcional en el mapa), foto de perfil
opcional (`HasPhoto`, 2026-10-13) y estado civil y nacionalidad
opcionales (`civil_status`, `nationality`, texto con el formato de los
nombres; Fernando, 2026-10-22: los pide el contrato de préstamo; se eligen
dato por dato al fusionar personas). Solo los nombres y apellidos son obligatorios. El resto se
agrega con migraciones cuando cada módulo lo pida.

**Zona de la persona** (Fernando, 2026-10-12: «que aparezca la zona de
donde es siempre, en todos los formularios»): vive en `people.zone_id`,
opcional, y sale en `shared/_person_fields` (todo formulario de persona,
con «Nueva zona»). La zona del productor **es la de su persona**
(`Producer has_one :zone, through: :person`; la migración
`MoveZoneToPeople` la pasó de `producers`). La compra sigue guardando su
propia zona.

**Roles en el formulario** (Fernando, 2026-10-12): todo formulario de
persona lleva una casilla por rol, Cliente, Colaborador y **Productor**
(`shared/_person_roles`), y **hay que marcar al menos uno**
(`Person#role_chosen`, solo cuando el formulario manda los roles; el
navegador avisa antes con `person_roles_controller.js`). Las casillas son
atributos de `Person` (`client_role=`, `collaborator_role=`,
`producer_role=` y `producer_kind` para un productor nuevo). Agregar o
quitar el rol de productor pide crear en `trading`; no se quita a quien
tiene compras, facturas o fincas. En el formulario del productor la casilla
«Productor» va marcada y fija.

**`dni` tiene 13 dígitos y `rtn` 14, solo números** [CONFIRMADO], y cada uno es **único por
persona** (validación + índice único parcial). Se aceptan con guiones o
espacios y se guardan solo los dígitos. **Ninguno es obligatorio**
[CONFIRMADO]: pueden quedar en blanco.

**Personas parecidas** (Fernando, 2026-11-18: ya iban 24 fusiones y 20
productores borrados): bajo los campos de toda persona
(`shared/_person_fields`), mientras se escribe, sale quién ya está
registrado con el mismo DNI, RTN o teléfono, o con todas las palabras de
los nombres (`PersonDuplicates`, `person_duplicates#show` en su frame,
`person_duplicates_controller.js`; para quien crea o edita Personas,
Productores o Carreros, `PersonDuplicatePolicy`). Solo avisa.

Los roles se asignan con casillas en el formulario de la persona. Las pantallas
de personas, clientes y colaboradores viven en el módulo `administration` y usan
sus permisos (`PersonPolicy`).

**4. Todo cambio de datos queda auditado.** Un modelo nuevo con datos del
negocio incluye `Auditable` y se agrega a `AuditEvent::AUDITED_TYPES` (un spec
verifica que coincidan). Cada evento guarda usuario (y su correo como copia),
acción, registro (con un `audit_label` legible aunque el registro se borre),
campos antes/después, IP y `request_id` (el mismo del código de referencia de
los errores).

- Se escribe en la misma transacción que el cambio: si el cambio se revierte,
  el evento también.
- Solo se agrega: `AuditEvent#readonly?` impide modificar o borrar eventos.
- Nunca se guardan secretos: `Auditable::SENSITIVE_ATTRIBUTES` se registra
  como `[FILTERED]` ("(oculto)" en pantalla).
- Inicio, cierre e intentos fallidos de sesión se registran en
  `SessionsController`.
- La pantalla (Administración → Auditoría) es solo para administradores y
  filtra por fechas, usuario, acción, entidad y texto, en páginas de 50.
  Los bots bloqueados por buscar direcciones de ataque (`scanner_ban`) se
  siguen auditando, pero no salen salvo con «Mostrar bloqueos de bots»
  (`AuditEventFilter#show_bot_blocks`, Fernando 2026-10-14).

**6. Todo debe cuadrar** (Fernando, 2026-11-18: «todo debe coincidir y no
pasar los límites»; el cliente compara las compras del día con lo que
dice la salida). Validaciones en el modelo, y en el formulario lo que el
navegador puede revisar:

- **Nada con fecha futura** (`NotInFutureValidator`, `validates :x,
  not_in_future: true`; por día en Tegucigalpa; solo al crear o cambiar la
  fecha, así lo guardado antes no bloquea otra edición): compras, salidas
  y su llegada, ventas, facturas, abonos y cobros, pagos a carreros,
  gastos de salida y de procesamiento, procesos, traslados, lotes, gastos,
  otros ingresos y transferencias. Sus campos llevan `max: latest_date` /
  `latest_datetime` (`DateLimitsHelper`).
- **Un lote solo lleva café que ya estaba en la bodega cuando salió**
  (`CoffeeBatch.latest_coffee`, `.late_for`, `.after?`, por minuto): no va
  a una salida o proceso un lote con compras o resultados de proceso
  posteriores a la salida o al pesaje del proceso; a un lote que ya salió
  no entra una factura o un proceso posterior; la salida no se mueve antes
  de su café, ni una compra o un resultado después de su lote.
- **Nota de peso única por comprador** (sin espacios, mayúsculas ni ceros
  a la izquierda: «073» es «73»).
- **La venta va después de la llegada** de cada salida (báscula del
  comprador), y la llegada no se mueve después de su venta.
- **Un proceso no pesa más de lo que entró** (brutas).
- Lo que ya estaba mal lo listan las revisiones de integridad
  (`integrity:shipments`: lotes con café posterior y notas repetidas;
  `integrity:sales`: ventas antes de la llegada, que `sales:recalculate`
  no toca).
- **Lo cerrado no se edita, para nadie, administradores incluidos**
  (Fernando, 2026-11-18): factura (se anula, ver Compra de café), compra
  facturada, abonos y cobros (solo se quita el último), venta (se anula
  sin cobros), salida pesada en destino o vendida y lotes de una salida
  vendida. Corregir = deshacer lo posterior y anular, y cada bloqueo dice
  en español qué hacer primero («Para corregirla, primero anula la
  venta»). Pasan por encima una tarea de Mantenimiento de datos
  (`Current.maintenance`) y **el usuario principal (id 1)** (Fernando,
  2026-11-22: «el único que pueda editar todo sin importar lo que sea»;
  `Current.unlocked?` en los modelos, `ApplicationPolicy#unlocked?` en las
  políticas): días cerrados, compra facturada o con abonos, salida pesada
  o vendida, lotes de una salida vendida, procesados o cerrados, y
  préstamo con abonos, y **la báscula del comprador de una salida pesada o
  vendida** («Editar» en su báscula; la venta se recalcula,
  `Sale#recalculate_weights!`). Lo que no tiene pantalla de edición
  (factura, venta, abonos y cobros) sigue igual.
- **No sale más café del que hay, desde el primer conteo** de ese estado
  en esa bodega (`StockGuard`, ver «Conteo de bodega»).
- **Motivo cuando una diferencia pasa su tolerancia** (Fernando,
  2026-11-18: pedir motivo, no bloquear): ver «Motivos de las
  diferencias» en Comercialización.
- **Cierre del día con candado** (Fernando, 2026-11-18: uno para todo el
  negocio): Administración → «Cierre del día»
  (`administration/day_closes`, `BusinessDayClose`,
  `BusinessDayClosePolicy`). Un administrador revisa la lista del día (la
  de «¿Cuadra hoy?» para ese día, `DailyCheck`, más «compras sin pagar
  completas»; si falta algo, marca que lo revisó) y lo cierra; cerrar un
  día cierra los anteriores. **Desde ahí nada con esa fecha o antes se
  registra, cambia, anula ni borra, para nadie** (`DayLock`, `locks_day
  :columna, free: [...]` en compras, facturas, abonos, pagos a carreros,
  salidas y su llegada, ventas, cobros, procesos y su resultado,
  traslados, conteos, arqueos, gastos, otros ingresos, transferencias,
  gastos de salida y de procesamiento, préstamos y abonos, anticipos y
  devoluciones, pagos y gastos de planilla, planilla interna, salidas de
  insumos y préstamos de los dueños; y los lotes de una salida o un
  proceso de un día cerrado, `CoffeeBatch#closed_day?`). `free` son las
  columnas que cambian por algo de un día abierto: el estado de pago de una
  factura o venta, `paid_off_on` de un préstamo, la báscula del comprador
  de una salida que salió antes, la factura de una compra, el dueño al
  fusionar personas, el gasto asignado a una salida, los motivos. La
  cuenta de lo de un día cerrado ya no cambia (Consolidación: antes del
  primer cierre). Solo el usuario principal (`data_exporter?`) **reabre el
  último día cerrado, con motivo**; todo queda en la auditoría. Una tarea
  de Mantenimiento de datos pasa por encima (`Current.maintenance`). El
  Inicio («¿Cuadra hoy?») lleva «Cerrar el día».
- **Hora del cierre** (cliente, 2026-12-18: cierran entre las 10 y las 11
  de la noche, «desde las 8»): **el día de hoy se cierra desde las 8:00
  p. m.** (`ClosingHour::TODAY_FROM`, `validates_closing_hour`), en
  «Cerrar el día», la confirmación del cierre de cada módulo y el cierre
  de combustible; antes, la pantalla dice desde qué hora. Los días de
  antes se cierran a cualquier hora. Quién confirma el cierre de un
  módulo no cambió.
- Decisiones de implementación, **pendientes de confirmar**: el cierre no
  exige que la lista esté completa (basta marcar que se revisó); lo
  registrado después sobre algo de un día cerrado (pago, llegada, cobro)
  sí entra con la fecha de hoy.
