# Comercialización (`sales`, Fernando, 2026-10-23)

Reglas generales (permisos, formularios, listas, «todo debe cuadrar») en el CLAUDE.md raíz y en `app/policies`, `app/views`, `app/models`. Los modelos de este módulo están en `app/models/` (carpeta plana).

Lo que ofrece el contrato: vender el café en inventario a exportadoras,
beneficios y otros compradores; el inventario sube con las compras y baja
con las ventas. Reglas que decidió Fernando el 2026-10-23 (respuestas a
`PREGUNTAS_COMPRAVENTA.md` §5–7, con las boletas de Beneficio Mendoza y
Café Henola: venta por QQ en Lempiras, documento del comprador,
contado/crédito, forma de pago) [CONFIRMADO]:

- **Inventario** (`CoffeeStock`): libras netas **por estado del café**. Las
  compras activas suman su `net_weight`; las salidas no anuladas restan su
  neto local. Se muestra también en QQ de compra (÷125). **Cada tarjeta de
  «Café en inventario» muestra solo las libras netas** (cliente,
  2026-10-26: «libras total netas siempre, pero al dar clic poder ver
  todos esos números»; reemplaza las tres cifras del 2026-10-25) y **abre
  el detalle de su estado** (`sales/stock_states#show`; la del total, de
  todos): libras netas, brutas (`CoffeeStock#gross_stock`), QQ, sacos,
  daño aplicado, «Valor del inventario» y sus **lotes** (**los sacos son
  brutas ÷ 165, enteros hacia abajo**: 71.9 son 71;
  `PurchaseCalculation.whole_sacks`, Fernando 2026-11-22; también en cada
  lote y en «sacos esperados»). El kárdex sigue
  debajo en Inventario («Ver movimientos» desde el detalle) y lleva
  brutas, netas y quintales de cada movimiento y de los saldos.
- **Netas y sacos, revisados** (`StockCheck`, `sales/_net_check`,
  Fernando, 2026-11-16): tarjeta en Inventario y en el detalle de cada
  estado: brutas, **netas esperadas** (brutas × el porcentaje de siempre:
  49 % húmedo, 88 % seco, 0.186 uva, de `PurchaseDefaults`), **netas
  calculadas** (compra por compra), la diferencia, **sacos esperados**
  (brutas ÷ 165) y **calculados** (lo que queda de los sacos de cada
  compra). «¿Por qué?» (solo administradores, `sales/stock_checks#show`,
  `Sales::StockCheckPolicy`) explica la diferencia: cada movimiento
  aporta sus netas − brutas × el porcentaje (compras: tara, daño y humedad
  distinta; salidas una por una: con lotes sacan las netas de sus compras,
  sin lotes las de su báscula; procesos y traslados), y juntos dan la
  diferencia.
- **Bodegas** (`Warehouse`, cliente, 2026-10-26) [CONFIRMADO]: se crean
  «Bodega 1» (por defecto, `main`) y «Bodega 2», se renombran y se agregan.
  Cada compra entra a una bodega (la de por defecto, salvo que se elija
  otra), cada salida y cada conversión sacan de una y el resultado de una
  conversión entra a la que se elija (`output_warehouse_id`). Inventario y
  el detalle se ven de todas o de una (pestañas, frame `stock-page` /
  `stock-state`); el kárdex de una bodega incluye sus traslados. **Traslados**
  (`WarehouseTransfer`, `sales/warehouse_transfers`): estado del café y
  **libras brutas** (cliente, 2026-10-30: «que pida libras brutas no
  netas»), de una bodega a otra; las netas salen de la proporción
  neto/bruto de ese estado en esa bodega (`WarehouseTransfer.ratio_for`) y
  el formulario las muestra como vista previa; se anulan. Lo ya registrado pasó a
  «Bodega 1» (migración `CreateWarehouses`); en una base nueva,
  `Warehouse.main!` crea «Bodega 1» con la primera compra. Decisiones de
  implementación, **pendientes de confirmar**: pasar de lo que hay en un
  traslado avisa sin bloquear (hasta el primer conteo, ver «Conteo de
  bodega»); una bodega usada se desactiva (no se
  borra) y solo sin café adentro y si no es la de por defecto.
- **Lotes** (`CoffeeLots`, cliente, 2026-10-26) [CONFIRMADO: «se priorizan
  las compras más viejas»]: cada compra (y cada resultado de conversión)
  es un lote; las salidas, conversiones y traslados toman café **de los
  lotes más viejos primero**. El detalle lista los lotes con café: de qué
  compra o proceso viene, cuándo entró, cuánto lleva en bodega, cuánto
  entró y cuánto queda, sacos y valor, con «Sale primero» en el más viejo
  de cada bodega; el traslado y las salidas dicen de qué lotes salió su
  café (`sales/_portions`). No se guarda nada: se recalcula en orden cada
  vez (anular o corregir algo reacomoda los lotes). Decisiones de
  implementación, **pendientes de confirmar**: se cuenta en libras netas;
  al sacar parte de un lote, sus sacos, daño y valor bajan en la misma
  proporción que las libras; una compra con fecha atrasada cambia qué
  lote salió antes.
- **Valor del inventario** (cliente, 2026-10-26) [CONFIRMADO]: valor de
  compra (lo pagado a los productores por el café que queda) + costos
  acumulados = costo total, y costo por libra neta. Los costos acumulados
  son **la comisión del carrero** de cada compra (respuesta 20) y, en el
  resultado de un proceso, los costos del café que entró más **sus gastos
  de procesamiento**. El combustible despachado va al costo de las salidas
  (ver «Combustible en el costo de las salidas»); personal y mantenimiento
  del vehículo se asignan a mano a la salida con «Asignar gastos»
  (Fernando, 2026-12-21).
- **Conteo de bodega y ajuste** (`StockCount`, Inventario → «Contar
  bodega» y «Conteos», `sales/stock_counts`, Fernando 2026-11-18: «me
  interesa lo del ajuste de inventario»): bodega, estado del café, fecha y
  hora, **libras brutas contadas**, sacos (opcional), motivo y
  observaciones. Guarda lo que decía el sistema en ese momento
  (`system_gross`, `system_net`; `CoffeeStock.new(at:)`) y el **ajuste**
  que deja el inventario como se contó: brutas = contadas − sistema; netas
  = contadas × la proporción neto/bruto del estado en esa bodega (o
  `CoffeeConversion.ratio_for` sin inventario) − netas del sistema. El
  formulario lo muestra al escribir (`count_preview_controller.js`). **El
  ajuste entra a todo**: inventario (`CoffeeStock`, `net_by_warehouse`),
  lotes (`CoffeeLots#count_events`), kárdex y reporte de inventario (kind
  `adjustment`, «Ajuste por conteo»), netas revisadas (`StockCheck`,
  parte `counts`) y el cuadre del día. Decisiones de implementación,
  **pendientes de confirmar con el cliente** (Fernando: «toma las mejores
  decisiones y luego el cliente decide»):
  - Motivos: secado u oreo, error de báscula, pérdida, sobrante, conteo
    inicial u otro (con detalle), obligatorio si hay diferencia.
  - **Contar 0 deja las netas en 0** (Fernando, 2026-11-22: la uva quedó
    en −0.05 lb netas por el redondeo de los procesos viejos): con brutas
    iguales a las del sistema el ajuste de netas es 0, salvo si se contó
    0; si el sistema tampoco tenía brutas, no es una diferencia (sin
    motivo, cualquier usuario).
  - Un ajuste de más del `SiteSetting#count_admin_percent` (2 % al inicio)
    de lo que dice el sistema solo lo registra un administrador.
  - **Faltante: sale de los lotes más viejos** y su valor es merma en
    lempiras (en su detalle); **sobrante: entra como lote sin costo**.
  - No se edita; un administrador lo anula con motivo si no hay un conteo
    posterior de ese estado y bodega. Un conteo va después del último.
  - **Desde el primer conteo** de un estado en una bodega, una salida, un
    proceso o un traslado que saca más de lo que hay (en ese momento y hoy,
    en netas) **no se guarda** (`StockGuard`, Fernando: «después del primer
    conteo»); antes, solo avisa como siempre.
- **Cuadre del día** (`StockReconciliation`, Inventario → «Cuadre del
  día», `sales/stock_reconciliation#show`, por día y bodega): por estado
  del café, al empezar + compras + procesos − salidas ± traslados (con
  bodega) ± ajustes = al cerrar, en brutas y netas, junto a los conteos
  del día; y por salida del día, las compras de sus lotes, la báscula
  local y la del comprador, con las diferencias en libras, % y lempiras
  (la merma al costo de sus lotes; la del comprador al precio de su venta).
- **Uva sin procesar** (`CherryAlert`, cliente, 2026-10-26) [CONFIRMADO]:
  un lote de uva que lleva **12 horas** sale con aviso y a las **24**,
  urgente; las dos horas se cambian en Configuración del sitio. Sale en el
  Resumen, en Inventario, en el detalle de la uva y en Tareas pendientes
  del Inicio («Uva sin procesar»), con «Procesar». **Solo avisa lo que
  hay** (Fernando, 2026-12-17: «solo deben mostrarse los avisos
  correctos»): un lote sin libras brutas no avisa (las 0.05 lb netas que
  dejó el conteo 7 por el redondeo de procesos viejos).
- **Conversiones de café** (`CoffeeConversion`, Fernando, 2026-10-25)
  [CONFIRMADO]: uva → pergamino húmedo y húmedo → pergamino seco, en dos
  pasos. Primero se pesan las **libras brutas que entran**: salen de su
  estado ese momento y quedan **«En conversión»** (tarjeta aparte en el
  inventario, `CoffeeStock#in_process_*`). Después se registra **un solo
  resultado**, las **libras brutas que salieron** en el estado nuevo, que
  se suman a él. **Las netas que entran = brutas × la proporción
  neto/bruto de ese estado en el inventario de ese día**
  (`CoffeeConversion.ratio_for`). **Lo que sale se pesa como una compra**
  (Fernando, 2026-10-25): brutas, sacos contados, humedad y daño, con
  `PurchaseCalculation` (`output_sacks`, `output_tare`,
  `output_humidity_percent`, `output_damage_percent`;
  `output_ratio_source` «weighed»); los resultados de antes usaron la
  proporción del estado nuevo y se quedan así. Se guardan la proporción y
  de dónde salió, pero **no se muestran en pantalla** (Fernando,
  2026-10-25: no es un dato claro para el usuario; solo salen en la
  auditoría). **El detalle compara las netas que entraron con las que
  salieron** («Lo que entró contra lo que salió», `net_difference`): si
  salen menos, el café rindió menos de lo que se pagó; la lista lo tiene
  como columna y la vista previa del resultado lo dice al escribir. Entran al kárdex (`conversion_out` / `conversion_in`) y al
  reporte de inventario. Pantallas: Comercialización → Conversiones,
  «Convertir café» en Inventario, con vista previa
  (`conversion_preview_controller.js`). Reglas **confirmadas** (Fernando, 2026-10-25): sin inventario de ese estado, la proporción
  sale de sus compras y, sin compras, del valor inicial de las compras
  (rendimiento de la uva, 1 − humedad del pergamino); pesar más de lo que
  hay avisa y no bloquea, pero **sin nada de ese estado en la bodega no se
  guarda** (cliente, 2026-10-30: el formulario avisa y apaga el botón;
  `CoffeeConversion#coffee_in_stock`, brutas a la fecha del pesaje); una conversión en conversión se anula (el café
  vuelve) y a una terminada se le quita el resultado; la vista previa usa
  la proporción de hoy aunque la fecha sea otra (el servidor usa la de la
  fecha). A una fecha (fin
  del día); de lo que salió, «en camino» y «pesado sin vender».
- **Lo que entra a procesar sale de las facturas** (Fernando, 2026-11-16)
  [CONFIRMADO: por % de cada factura, como en lotes; un solo 100 % entre
  lotes y procesos; húmedo → seco también toma procesos terminados; los
  procesos de antes se quedan así]: «Procesar café» ya no pide las lb
  brutas: se marcan **lotes** libres de ese estado y bodega (o «Nuevo
  lote» con sus facturas, como en «Nueva salida»;
  `sales/shipments/_batches_field` con `scope: "coffee_conversion"`) y
  las lb brutas y netas que entran son las de los lotes
  (`CoffeeConversion#batch_ids`, `input_ratio_source` «batches»). **Un lote
  va a una salida o a un proceso** (`coffee_batches.coffee_conversion_id`,
  `CoffeeBatch#processing`, `processed?`); en un proceso queda fijo (sus
  facturas no cambian, no se borra) y anular el proceso lo deja libre. El
  proceso saca del inventario el café de sus lotes (`CoffeeLots`, como una
  salida con lotes). **También «¿Qué café lleva?»** (Fernando, 2026-11-22:
  «seleccionar facturas para procesar»): el mismo de «Nueva salida»
  (`sales/shipments/_coffee_field` con `scope: "coffee_conversion"`); las
  facturas marcadas forman un lote solo junto con el proceso o nada
  (`CoffeeConversionsController#save_with_lot`, `ShipmentLot` con el
  proceso) y su parte se suma a las lb brutas que entran
  (`batch_picker_controller.js` oye `shipment-coffee:summed`). **El proceso
  de uva se revisa contra las brutas** del inventario (`StockGuard`
  `side: :gross`, Fernando 2026-11-22: «solo deberían ser las brutas para
  poder procesar»); húmedo → seco sigue en netas.
- **Procesar café** (cliente, 2026-10-26) [CONFIRMADO]: en la interfaz las
  conversiones se llaman **procesos** («Procesar café», Comercialización →
  Procesos; solo cambiaron los textos). Cada proceso nuevo lleva su
  **lugar** (`ProcessingSite`: máquinas ecológicas de otros, el patio, la
  secadora; catálogo con «Es del negocio», se desactiva). **Cada tipo de
  proceso tiene su propia lista de lugares** (cliente, 2026-10-30): el
  lugar marca sus procesos (`ProcessingSite#from_states`: uva → húmedo,
  húmedo → seco, o los dos), «Procesar café» solo muestra los del proceso
  elegido (`conversion_preview_controller.js`), «Nuevo lugar» abre con ese
  proceso marcado, el servidor rechaza un lugar de otro proceso y la lista
  de lugares filtra por proceso. Decisión de implementación, **pendiente
  de confirmar**: un mismo lugar puede hacer los dos; los ya registrados
  quedaron con los procesos en que se usaron, y los nunca usados con los
  dos (migración `AddFromStatesToProcessingSites`). El campo del peso dice
  «lb brutas a procesar». Y su **rendimiento
  estimado**: libras brutas del estado nuevo por cada 100 que entran,
  **37.95 % de uva a húmedo y 50 % al secar** (respuestas 2 y 21–22),
  editable en cada proceso y en Configuración del sitio
  (`cherry_yield_percent`, `drying_yield_percent`). Es solo una proyección:
  el resultado se pesa. Al secar se anota, opcional, la **humedad al
  entrar**. El detalle muestra **lo estimado contra lo real**, el
  rendimiento real, la **merma** (brutas que entraron − brutas que
  salieron) y el **promedio** de los procesos terminados de ese estado
  (`CoffeeConversion.average_yield_percent`), que también sale al mandar a
  procesar. La lista filtra por lugar y tiene el rendimiento real.
- **Costo del proceso** (Fernando, 2026-12-17: «las facturas que se
  seleccionan costaron un dinero, lo que se invirtió de dinero más los
  gastos serían el costo total»): `CoffeeConversion.costs_for` /
  `#cost` (`Cost`: lo pagado por el café que entró, su parte de cada
  factura por `CoffeeLots`; comisión de carreros y procesos anteriores;
  gastos de este proceso; total y por libra neta que salió, o que entró
  si sigue en proceso). Sale en el detalle («Costo del café en este
  proceso») y como columna «Costo total» en la lista (calculado una vez
  para toda la página). No en «Procesar café».
- **Resultado de varios juntos** (Fernando, 2026-12-17: el cliente anuló
  los procesos 28–37 y los rehízo en el 0040 para pesarlos juntos):
  `ConversionGroupResult` (`sales/conversion_group_results`,
  `/sales/conversions/together`, botón en Procesos para quien puede
  registrar resultados). Solo **procesos en proceso del mismo tipo y del
  mismo lugar**, al menos 2. Se pesa el total una vez y se reparte **por
  las libras brutas que entró cada uno**: brutas con 2 decimales (el
  último lleva el resto), sacos por residuos mayores con al menos 1 por
  proceso; humedad, daño, fecha y bodega iguales. Rendimiento estimado y
  humedad al entrar del resumen = promedio pesado por brutas. Cada
  proceso queda terminado como si se registrara solo, con el mismo
  `result_group` (uuid); **«Quitar el resultado» en uno lo quita de todos**
  (`#result_mates`, `#reopen_with_mates!`), y el detalle lista los otros.
- **Nueva salida** (cliente, 2026-10-26) [CONFIRMADO]: el botón principal
  del módulo primero pregunta para qué sale el café: **venta** (la salida
  de vehículo), **procesamiento** («Procesar café») o **traslado** entre
  bodegas (`sales/departures#new`); cada uno abre su formulario. Las dos
  últimas no son ventas.
- **Gastos de procesamiento** (`ProcessingCost`, cliente, 2026-10-26)
  [CONFIRMADO]: desde el detalle del proceso, «Registrar gasto»: flete,
  secado, mano de obra, carga y descarga, alquiler de patio o secadora,
  combustible u otro (con detalle). Se cobra por **monto total**, **por
  libra** o **por quintal**; por unidad se elige sobre qué café (lo que
  entró o, ya con resultado, lo que salió), libras brutas o netas y el
  quintal de 100, 120 o 125 lb, y **se guarda la base** (libras, cantidad,
  precio, monto). Fecha, forma de pago y cuenta (opcional, como los pagos
  de los otros módulos: `MoneyMovements` `processing_costs`,
  `AccountBalance`, Consolidación). Se suman al valor del café que salió
  (`CoffeeLots`) y el detalle dice el total y el gasto por libra neta que
  salió. Se registran o se quitan, no se editan. Decisiones de
  implementación, **pendientes de confirmar**: un gasto nuevo empieza con
  la forma de cobrar del último gasto de ese lugar; un proceso con gastos
  no se anula y uno con gastos sobre lo que salió no pierde su resultado
  (quitarlos primero). El kárdex
  (`StockLedger`, `sales/stock#show`) lista cada compra y salida con el
  saldo después de cada una.
- **Salida de vehículo** (`Shipment`): comprador, estado del café, remisión,
  transportista y vehículo **de sus catálogos** (`Carrier`, `Vehicle`: dos
  catálogos sueltos, Fernando, 2026-10-25; Comercialización →
  Transportistas y Vehículos, con su ficha y sus salidas, «Nuevo» desde la
  salida) y **motorista**. **«Camiones» pasó a «Vehículos»** (Fernando,
  2026-11-04): cada vehículo lleva **su tipo, obligatorio**, de un catálogo
  editable, `VehicleType`, Vehículos → «Tipos de vehículo»: se agregan,
  renombran y desactivan, nunca se borran; uno desactivado no se elige y
  quien lo tiene lo conserva; «Nuevo tipo» desde el formulario del
  vehículo. La migración `RenameTrucksToVehicles` creó «Camión» y
  «Pick-up» y dejó como «Camión» los que había; la auditoría vieja pasó a
  `Vehicle`. El motorista es un empleado de la planilla interna o un nombre
  escrito (`driver`, `driver_name`). **Transportista o motorista, uno o el
  otro** (cliente, 2026-10-30): «¿Quién lo lleva?» (`Shipment#transport_mode`,
  no se guarda; `transport_choice_controller.js`) muestra uno y vacía el
  otro; el vehículo va con cualquiera. Con transportista, opcional, el
  **precio del viaje** (`trip_price`, lo que se le paga por ese viaje), en
  el detalle y sumado en su ficha. Las salidas de antes con los dos se
  quedan así. **Motoristas** (Fernando, 2026-11-23): solo los empleados
  de rol «Chofer» o «Conductor» y los marcados **«Maneja»** en la planilla
  interna (`StaffMember#drives`, `StaffMember.drivers`; la migración marcó a
  David Espinal Díaz y Emanuel Espinal); el servidor rechaza a otro. «Nueva salida» dice el número que tendrá
  (`Shipment.next_number`; el real se da al guardar). **Remisión impresa**
  (Fernando, 2026-11-12, con la foto del talonario del cliente) [CONFIRMADO]:
  «Imprimir remisión» en el detalle y «Remisión» en la lista (no en una
  anulada) abren `sales/remissions#show` (ver la salida, original y copia
  en hojas separadas). Lleva los campos del talonario en su orden: **número
  = el de la salida** (Fernando, 2026-11-13: «como número de remisión pon
  el número de salida, pero en ningún lado debería decir número de salida
  porque es número de remisión»: en toda pantalla el número de la salida
  se llama «Remisión», p. ej. «Remisión 0012»; el campo escrito a mano se
  quitó, migración `RemoveRemissionNumberFromShipments`, que pasa lo escrito a
  observaciones);
  lugar y fecha = ubicación del negocio y fecha de salida; destino =
  dirección del comprador; para = comprador; sacos (de la báscula local);
  **latas y equivalentes QQ oro en blanco** (no se guardan; el QQ oro sigue
  abierto); enviadas por = **propietario** y dirección = ubicación del
  negocio; motorista con teléfono e identidad (de su persona; escrito a
  mano, solo el nombre; con transportista, en blanco; en «Nueva salida»,
  al elegir al motorista salen su identidad y su teléfono debajo y
  «Editar» a la derecha abre su persona en el modal sin perder la salida,
  `sales/driver_cards#show`, Fernando, 2026-11-13); tipo, marca, color
  y placa del vehículo; observaciones; firmas de remisor, recibí conforme
  y motorista. El encabezado lleva además «De: propietario» y los
  teléfonos (`shared/_print_letterhead` con `contact: true`), que se
  escriben en Configuración del sitio (`owner_name`, `phone`,
  `secondary_phone`, opcionales). El precio del
  viaje **sale de una cuenta** (clienta, 2026-12-21: «caja principal»):
  forma de pago y cuenta en el formulario, por defecto la sugerida para
  efectivo (`MoneyAccount.default_for("cash")`), se cambia; se paga el
  día de la salida (`trip_paid_on`), con la confirmación de dinero, y sale
  en saldos y en Movimientos («Viaje del transportista»). Anular la salida
  lo devuelve. Las salidas de antes sin cuenta no movieron dinero. Suma al
  costo de la salida (Fernando, 2026-11-12). Lo que las salidas tenían escrito
  (transportista, placa) pasó a los catálogos en la migración. Se pesa en la **báscula local** (`origin_*`) y, al
  llegar, en la **del comprador** (`destination_*`, con nota de peso y
  fecha; `ArrivalsController`). **En la del comprador la tara es ½ lb por
  saco** (Fernando, 2026-11-23: «siempre en todos los compradores restan
  media libra por saco»; `PurchaseCalculation::BUYER_TARE_PER_SACK`), con
  los sacos reales. Cada neto usa **el mismo cálculo de la compra** (`PurchaseCalculation` con sacos contados: bruto − 1 lb × saco,
  menos humedad y daño; uva × rendimiento), que guarda tara y neto y solo
  se recalcula si cambia una entrada. `weighing_calculator_controller.js`
  es la vista previa (y avisa, sin bloquear, si sale más que el
  inventario). La báscula local se escribe **en una cifra o por pesadas**,
  como en compras (`ShipmentWeighing`, Fernando, 2026-10-25): por pesadas,
  el bruto y los sacos son la suma y no se escriben. Etapas (`SalesLifecycle`): salió → pesada en destino →
  vendida → cobrada. Número correlativo con bloqueo consultivo.
- **Remisión de un proceso** (Fernando, 2026-12-04): «Imprimir remisión» en
  el detalle del proceso (no en uno anulado) abre
  `sales/conversion_remissions#show` (original y copia), con el diseño de la
  de la salida. **Numeración aparte** del talonario de las salidas: es el
  número del proceso. Destino = el lugar de procesamiento; «Entró» lleva los
  **sacos que entran** (`input_sacks`, obligatorio al mandar a procesar; los
  procesos de antes no tienen) y las libras brutas; «Salió», los sacos y
  libras del resultado (en blanco mientras está en proceso). **Motorista y
  vehículo opcionales** (hay procesos aquí y en empresas de terceros):
  `driver` (empleado que maneja, como en la salida) o `driver_name`
  escrito, y `vehicle` del catálogo. Lo que falta sale como línea en blanco.
- **Lotes de café comprado** (`CoffeeBatch`, Fernando, 2026-11-13)
  [CONFIRMADO]: Comercialización → Salidas → «Lotes»
  (`sales/coffee_batches`, permiso de Salidas), los más recientes primero.
  Un lote tiene **fecha, bodega, estado del café y un límite de libras
  brutas**, y toma **un % de facturas de compra** (`CoffeeBatchInvoice`):
  solo facturas de su estado con todas sus compras en su bodega; **entre
  todos los lotes una factura no pasa del 100 %** y el lote **no pasa de su
  límite** (brutas de las compras × %). **También procesos terminados**
  (Fernando, 2026-11-16) [CONFIRMADO: un lote puede mezclar facturas y
  procesos; un proceso en curso no entra]: `CoffeeBatchConversion`, un % de
  lo que salió de un proceso terminado del estado del lote cuyo resultado
  entró a su bodega, sin pasar del 100 % entre lotes; se eligen en la misma
  pantalla de «Agregar facturas» (tabla «Procesos terminados»). Su valor es
  su parte de lo que costó el café del proceso y de sus costos
  (`CoffeeBatchConversion.output_values`, con `CoffeeLots`), que en el costo
  de la salida va como «Comisión de carreros y procesos». Un proceso con
  partes en lotes no cambia ni quita su resultado (sacarlo antes de los
  lotes). Al elegir facturas, junto a la
  parte (%) de cada una sale lo que equivale en libras brutas y, debajo,
  netas (`batch_shares_controller.js`, Fernando, 2026-11-13); **para muchas
  a la vez** (Fernando, 2026-11-15): la casilla del encabezado marca todas
  las cargadas, Shift + clic marca un rango y «Llenar el lote» las marca en
  el orden de la lista hasta llenarlo (la última con la parte que cabe).
  **Los administradores ven en la misma lista, en gris** (Fernando,
  2026-11-16), las facturas de ese estado y bodega que ya están completas
  en lotes («Ya en Lote 0001 (100%)»), sin poder elegirlas; la casilla
  «Mostrar las que ya están en lotes» viene marcada y las oculta. **También
  desde «Facturar compras»** (Fernando, 2026-11-13): «Lote (opcional)» y la
  parte (%), 100 por defecto; solo se eligen los lotes del estado y la bodega
  de las compras marcadas, con espacio y no en una salida vendida (para
  nadie), y al marcar compras o cambiar el % sale lo que toma en
  brutas y netas y lo que le queda al lote; si pasa del límite, dice el % que
  cabe y no deja enviar (`invoice_batch_controller.js`). Factura y lote se
  guardan juntos o nada (`InvoiceIssuer`); pide lo mismo que agregar
  facturas al lote (`CoffeeBatchInvoicePolicy#create?`). Después, el lote
  de una factura se cambia desde el lote («Editar factura» se quitó el
  2026-11-18). **El lote guarda las libras brutas
  y netas que tomó de cada factura** (Fernando, 2026-11-13): si una compra
  facturada cambia (desde el 2026-11-18, solo en una tarea de Mantenimiento
  de datos) y la factura **sube** de peso, el lote se
  queda con sus libras, su % baja solo y lo que subió **queda libre**, sin
  lote, para que las salidas no cambien (`CoffeeBatchInvoice.rebase!`); si
  **baja** (brutas o netas) por debajo de lo que tomaron sus lotes, **no se
  guarda** (`Purchase#keeps_its_lots`). **En una salida vendida los lotes
  no cambian, para nadie** (Fernando, 2026-11-18; del 2026-11-13 al 18 un
  administrador podía): ni el lote, ni sus facturas o su %, ni los lotes
  de la salida (`CoffeeBatch.sold_editable?`: solo fuera de una solicitud
  o dentro de una tarea de Mantenimiento de datos, `Current.maintenance`,
  que pone `Maintenance::Runner`; políticas de lotes, facturas del lote y
  lotes de la salida). **Un lote que salió queda cerrado con las libras
  que lleva, aunque no llene su límite** (cliente, 2026-12-17: «al salir
  deberían quedar cerrados con las libras ocupadas»): en una salida, vendida
  o en camino, (o en un proceso) `CoffeeBatch#room` es 0, no sale en
  «Facturar compras» y no se le agregan ni quitan facturas o procesos
  (`lot_shipped`; políticas `open? = !taken?`; el usuario 1 sí). Para
  cambiarlo, primero se quita de la salida. Valor y comisión salen de las netas que
  tomó contra las de la factura (`NET_SHARE_SQL`). Ver sus facturas pide además ver
  Facturas. **Los lotes van en las salidas en vez de las facturas**: cada
  lote completo a una sola salida, una salida con uno o varios lotes, del
  mismo estado y bodega. En «Nueva salida» salen los lotes libres de ese
  estado y bodega para marcar, y **«Nuevo lote»** lo crea en una ventana y
  sigue a elegir sus facturas; al terminar vuelve marcado
  (`coffee_batch:created`, `batch_picker_controller.js`). Desde el detalle,
  «Agregar lotes» (`sales/shipment_batches`) y «Quitar». **La salida con
  lotes saca del inventario el café de sus lotes** (su parte de cada
  compra, no lo más viejo; `Shipment::STOCK_NET_SQL`, `CoffeeLots`): baja
  lo del lote completo; sin lotes sigue bajando su neto local, lo más viejo
  primero. Las facturas que ya estaban en salidas pasaron a un lote por
  salida (migración `CreateCoffeeBatches`). Decisiones de implementación,
  **pendientes de confirmar**: una factura entra solo si todas sus compras
  están en la bodega del lote (el café trasladado no entra); anular la
  factura la saca de sus lotes; un lote en una salida no se borra; si a una compra del lote ya no le
  queda café, lo que falta sale de lo más viejo.
- **Cerrar un lote sin salida** (Fernando, 2026-11-22: las facturas del
  Lote 0027 nunca se registraron en una salida, por mala gestión): un
  **administrador** lo cierra desde su detalle con un **motivo**
  (`CoffeeBatchClosing`, `sales/coffee_batch_closings`,
  `CoffeeBatchPolicy#close?`). Deja de salir en «Nueva salida», «Procesar
  café», «¿Qué café lleva?» y «Facturar compras» (`CoffeeBatch.free` excluye
  `closed_at`); sus facturas y procesos se quedan en él (no se agregan ni
  quitan, la factura no se anula) y **las compras siguen activas: los QQ de
  los productores no cambian**. Con **«Su café ya no está en la bodega»**,
  un ajuste por conteo (`StockCount`, motivo «Otro») deja ese estado y
  bodega en lo de hoy − las brutas del lote (`coffee_batches.stock_count_id`);
  sin marcarla, el inventario no cambia. «Reabrir lote» lo deja libre y
  anula el ajuste, mientras no haya un conteo después. Filtro «Cerrados sin
  salida» en Lotes.
- **«¿Qué café lleva?»** (Fernando, 2026-11-18: armar lotes por % les
  costaba mucho): en «Nueva salida» (y al editarla en camino), las facturas
  con parte libre de ese estado y bodega, la compra más vieja primero
  (`ShipmentLot.options`, `sales/shipments/_coffee_field`,
  `shipment_coffee_controller.js`), con «Compras de hoy», «Desde la última
  salida» (de ese estado y bodega), «Todo» y «Ninguna», y lo que lleva
  (estas facturas y los lotes marcados) contra las brutas de la báscula
  local. **La merma al escribir** (Fernando, 2026-11-29): bajo lo que
  lleva, «Merma: X lb brutas · Y lb netas (Z %)» (o «Pesó más…») contra la
  báscula local y las netas de su vista previa
  (`weighing-calculator:weighed`, `shipment_coffee_controller.js#showShrink`),
  en rojo si pasa la tolerancia de merma. **También los procesos terminados** (Fernando, 2026-11-22: «en
  salida seleccionar procesos»), en su propia tabla debajo de las facturas,
  del estado y la bodega de la salida, con su «Lleva (%)»
  (`ShipmentLot.process_options`, `CoffeeBatchConversion`); **el lote toma
  primero las facturas** y después los procesos. Al guardar, las marcadas forman **un lote solo**, cada una con
  el % escrito en su casilla «Lleva (%)» (empieza en lo que le queda y no
  pasa de ahí; Fernando, 2026-11-20) (`ShipmentLot#call`, mismas reglas de
  `CoffeeBatchInvoice`), junto con la salida o nada
  (`ShipmentsController#save_with_lot`). Para quien puede armar lotes con
  facturas. La pantalla de Lotes queda para los casos especiales.
- **Modo colchón** (Fernando, 2026-11-29) [CONFIRMADO: un switch por
  usuario; solo el Resumen de Comercialización]: arriba del Resumen, «Modo
  normal» / «Modo colchón» (`User#sales_cushion`,
  `sales/cushion_modes#update`). En modo colchón las **libras, quintales y
  lempiras** de esa página salen **sin decimales, cortados hacia el cero**
  (5.86 → 5; −5.86 → −5) y al pie, **«Colchón de decimales»**, la suma de
  todo lo cortado por unidad, con su signo (lo de «Hoy» también está en la
  temporada: cuenta dos veces). Los porcentajes no cambian. Lo hace
  `DecimalCushion`: `Sales::HomeController` pone `@cushion` y los helpers
  (`format_pounds`, `format_quintals`, `format_money`, `signed_pounds`,
  `format_shrink`) cortan solo mientras la vista lo tiene; ninguna otra
  pantalla, impreso ni reporte cambia.
- **Merma** (Fernando, 2026-11-13) [CONFIRMADO]: **lo que dicen las compras
  de sus lotes − lo que pesó la báscula local**, en libras **brutas y
  netas** (brutas primero); positiva = se perdió peso, negativa = pesó
  más (`Shipment#shrink_gross` / `#shrink_net`, `#shrink_percent` sobre el
  neto de las compras). Sale en el detalle de la salida, en la lista
  (columna y filtro «Merma»: con merma, pesó más, sin lotes;
  `ShipmentFilter#shrink`), en el **Resumen de Comercialización** (merma de
  la temporada: total, con merma, pesaron más y salidas sin lotes; **cada
  cifra abre la lista filtrada**, `ShrinkSummary`) y en el reporte de
  salidas (cifras y medidas). Sin lotes o sin báscula local no hay merma.
- **Costo de la salida** (Fernando, 2026-11-12) [CONFIRMADO]: en el
  detalle de la salida, «Costo de la salida» (`ShipmentCostSummary`,
  `sales/shipments/_cost`) = **el café de sus lotes** (lo pagado a los
  productores, en la parte de cada compra; antes, sus facturas completas)
  + **la comisión de carreros** de esas compras en la misma parte + **sus
  gastos** + **el precio del viaje**; también por libra neta que salió.
  Sin lotes dice que **falta el costo**.
  - **Gastos de la salida** (`ShipmentCost`, `sales/shipment_costs`), como
    los de procesamiento: flete, mano de obra, carga y descarga,
    combustible u otro (**lista pendiente de confirmar**); monto total, por
    libra o por quintal sobre el peso local o del comprador (este solo ya
    pesada en destino), brutas o netas; fecha, forma de pago y cuenta
    (`MoneyMovements` `shipment_costs`, `AccountBalance`, Consolidación).
    Se registran o se quitan. **Con comprobante opcional** (Fernando,
    2026-11-16): la foto o el PDF, en la misma tabla que los de los gastos
    (`ExpenseReceipt` con `expense_id` o `shipment_cost_id`, uno de los dos;
    `HasReceipt`), y «Comprobante» en la lista de gastos de la salida.
  - **Gastos de Control financiero asignados** (`Expense#shipment_id`,
    `sales/shipment_expenses`): «Asignar gastos» lista los gastos (no
    inversiones) sin salida, con sus filtros (este mes por defecto); se
    marcan y se asignan (al asignar, a quien puede editar el gasto, se le
    sube en su fila el comprobante que le falte); un gasto a una sola salida; siguen siendo gastos de
    Control financiero (no mueven dinero). Pide editar en Salidas y ver
    Gastos (`ShipmentExpensePolicy`).
  - Decisiones de implementación, **pendientes de confirmar**: anular la
    salida deja libres sus lotes y gastos asignados; una salida con
    gastos registrados no se anula hasta quitarlos (como un proceso).
- **Sin báscula local** (Fernando, 2026-11-12) [CONFIRMADO]: un
  **administrador** marca «Sin báscula local» en la salida
  (`skip_origin`, `origin_skippable` lo pone el controlador;
  `skip_origin_controller.js` apaga ese `<fieldset>`): se guarda **sin
  peso ni sacos locales** (`origin_*` vacíos, `Shipment#origin_missing?`).
  Mientras tanto **no saca café del inventario** (existencias, lotes,
  kárdex) y **no tiene diferencia entre básculas**: sale «Sin báscula
  local» (`weight_difference`), no cuenta para la tolerancia ni para la
  diferencia en lempiras; una venta con una salida así no tiene neto local
  (`Sale#origin_net_weight` vacío, `SaleSummary` compara solo las
  completas). **Se completa después** editando la salida, cualquiera con
  permiso de editar, **aunque ya esté vendida** (`ShipmentPolicy#open?`,
  `closed_once_weighed`); entonces la venta toma su neto local
  (`Sale#recalculate_weights!`).
  Guardar otra cosa (el peso en destino) la deja vacía
  (`origin_left_empty?`). El detalle avisa con «Completar báscula local».
  **Desde el 2026-11-29 toma el peso de sus lotes** (Fernando: «que tome
  el peso del lote y que pueda colocar los sacos que lleva ese camión»):
  marcada, las brutas y netas locales son las de sus lotes y facturas de
  «¿Qué café lleva?» (`Shipment#origin_from_lots`, `origin_from_its_lots`;
  sin humedad, daño ni tara), se escriben **los sacos** (obligatorios,
  salen en la remisión), la merma queda en 0 y la diferencia con el
  comprador es contra ese peso; **sin lotes ni facturas no se guarda**. Si
  cambian sus lotes (también al quitar uno desde el detalle), el peso se
  vuelve a tomar; desmarcarla vuelve a la báscula escrita. Las de antes con
  lotes, con la tarea `shipments:origin_from_lots`
  (`Maintenance::OriginFromLots`, recalcula su venta; sus sacos quedan
  vacíos).
- **Pesadas: abiertas en camino, cerradas al pesar en destino** (Fernando,
  2026-11-18: «que no se pueda editar ... ni salidas»; reemplaza lo del
  2026-11-15, cuando un administrador editaba las pesadas de una vendida).
  En camino, cada báscula tiene «Editar» y «Quitar»
  (`sales/shipments/_weighing`; quitar la local, administradores, como «Sin
  báscula local»). **Pesada en destino o vendida, la salida no cambia para
  nadie** (`Shipment#closed_once_weighed`, `ShipmentPolicy#open?`): solo
  observaciones, transportista, vehículo y motorista, y antes de la venta
  el precio del viaje y anularla; una báscula local vacía se completa
  igual. Para corregirla: sin vender, **«Quitar» la báscula del comprador**
  (vuelve a «En camino», `Shipment#remove_destination!`,
  `sales/shipment_scales#destroy`) y se pesa de nuevo; vendida, primero se
  anula la venta. El detalle lo dice bajo la báscula del comprador
  (`data-closed-scales`). Para lo que ya quedó descuadrado,
  `integrity:sales` y `sales:recalculate` en Mantenimiento de datos
  (`Sale#recalculate_weights!`).
- **Diferencia entre básculas**: neto del comprador − neto local, en lb y
  %, en la salida, la venta, las listas y los reportes. Se **resalta** si
  pasa (más o menos) la **tolerancia** de Configuración del sitio
  (`weight_tolerance_percent`, **vacía al inicio**: sin ella no se resalta
  nada; `WeightTolerance`). Anular la venta antes de cobrarla lo decide el
  usuario.
- **Motivos de las diferencias** (Fernando, 2026-11-18) [CONFIRMADO: pedir
  motivo, no bloquear]: dos tolerancias en Configuración del sitio, la de
  **merma** (`shrink_tolerance_percent`: compras de sus lotes ↔ báscula
  local, sobre `shrink_percent`) y la de **diferencia de peso** (báscula
  local ↔ comprador). Vacías, no se pide nada. Pasada una (más o menos),
  el formulario que la entra pide el motivo (`Shipment#asking_reasons`,
  `#reasons_given`): «Nueva salida»/editar pide «Motivo de la merma» (al
  cambiar lotes o báscula local) y el peso en destino «Motivo de la
  diferencia con el comprador» (sale al pasar la tolerancia,
  `weighing_calculator_controller.js`). Si pasa sin formulario (lotes
  agregados después), el detalle lo marca en rojo («Falta») con «Anotar
  motivo» (`sales/shipment_reasons`, `ShipmentPolicy#explain?`: editar en
  Salidas, no anulada; **también pesada o vendida**, como las
  observaciones). Los motivos salen en el detalle y en el cuadre del día
  (`Shipment#missing_reasons`).
- **«Liquidar salida»** (Fernando, 2026-11-18: cada venta lleva una sola
  salida): en el peso en destino (`sales/arrivals`, sección «Liquidar:
  vender y cobrar con este peso», `_settle_fields`,
  `arrival_sale_controller.js` con el total al escribir) y en el detalle
  («Liquidar salida», `open_settle`), para quien puede vender. «Guardar y
  liquidar» (`settle_now`) guarda el peso, la venta con la fecha de la
  nota de peso y su cobro, juntos o nada (`ArrivalsController#save_and_sell`,
  `SaleIssuer`). La foto de la nota de peso sigue pendiente.
- **Salida vendida en partes** (Fernando, 2026-12-19: un contrato se
  llevó parte del camión y el resto se vendió a otro comprador a otro
  precio). **Todo se hace en una pantalla, «Repartir el camión»**
  (Fernando, 2026-12-21: «parte por parte» no se entendía;
  `ShipmentSplitsController`, `ShipmentSplit`,
  `shipment_split_controller.js`): una fila por comprador (báscula, nota
  de peso y precio), «+ Agregar comprador», la barra en vivo (llevó,
  repartido, regresa, queda) y al final qué pasa con lo que queda
  («Todavía queda», «Ya no queda» o «Regresa a bodega» con su báscula
  local). **Se guarda todo o nada**; cada venta queda por cobrar y se
  cobra desde su venta. El peso en destino pregunta primero «¿A quién se
  vende este camión?» (todo a su comprador o repartido); también se abre
  desde la salida («Repartir entre compradores», «Agregar comprador»,
  «Quedó café en el camión» de una vendida entera, «Vender» de una parte
  1 sin vender). Mientras queda café, el paso a paso dice «Repartida
  entre compradores» (`SalesLifecycle.for_parts`). **La báscula del
  comprador de la salida es la parte 1**; cada otra parte es un
  `ShipmentPart` con **su comprador, su báscula (tara ½ lb por saco) y su
  nota de peso** (única por comprador, también entre partes y salidas,
  `Shipment.weight_note_taken`), y se vende al guardarla
  (`ShipmentSplit#save`, `SaleIssuer part_ids:`,
  `SaleLine#shipment_part`): **una venta más**, que se imprime, se cobra
  por abonos y se anula; **anular la venta anula la parte** y sus libras
  vuelven a «Queda». **No hay contratos**: el precio por quintal de la
  venta ya lo cubre. «Queda por vender» = neto local − netos de las
  partes (`left_to_sell`; el aviso de pasarse no bloquea,
  `part_remaining_controller.js`). Termina con «Es la última parte»,
  «Ya no queda más» (`parts_finished_at`, se reabre con «Todavía queda
  café») o «Regresar a bodega» (`ShipmentReturn`, uno por salida, pesado
  en la báscula local con su tara): entra al inventario y al kárdex
  («Regreso de salida»), y a los lotes con su parte del valor del café.
  Se quita mientras su día esté abierto y el café siga en la bodega.
  Estado «Queda por vender» (`selling`) en el detalle, la lista, Tareas
  pendientes y el Inicio. Mientras queda, cada parte toma su propio neto
  como neto local y la salida no tiene diferencia; al terminar, el neto
  local (menos lo que regresó) se reparte por libras entre las partes
  (`Shipment#local_share`, `Sale#refresh_local_shares!`) y la diferencia
  es partes + regreso − local (`COMPARED_NET_SQL`). **Gastos y fletes de
  toda la salida se reparten por libras; uno de una sola parte se asigna
  a esa parte** (`Expense`/`ShipmentCost#shipment_part`, «Costo por
  parte» en `ShipmentCostSummary#by_part`). Confirmado por
  Fernando (2026-12-21): el regreso se pesa con tara local; el lote del
  regreso vale en proporción a su neto; un gasto no se asigna a la parte
  1 (va a «Toda la salida» o a otra parte); la báscula del comprador no
  se quita mientras haya otras partes o regreso.
- **Venta** (`Sale`, `SaleIssuer`, como «Facturar compras»): **salida
  primero, venta después**: agrupa salidas **del mismo comprador** ya
  pesadas en destino y libres (líneas `SaleLine`, con sus pesos y monto;
  índice único parcial: una salida en una sola venta activa). Se cobra con
  el **peso del comprador**, **por libra o por quintal**. Las libras del
  quintal son **120 por defecto y se pueden cambiar en cada venta**
  (`Sale#quintal_pounds`, Fernando, 2026-10-25; antes un fijo de 100 lb):
  la venta guarda las suyas, y sus QQ, total, listas, cierre y reporte usan
  las de cada venta. El precio se llama «Precio por quintal» o «Precio por
  libra» según lo que se marque, y las libras por quintal solo salen por
  quintal
  (`Sale.amount_for`). Guarda netos y total. Documento del comprador
  (factura o comprobante). Imprimible (nota de venta, original y copia).
- **Dos quintales, dos nombres** (Fernando, 2026-10-25): el inventario,
  las compras y el kárdex dicen **«QQ de compra»** (÷ 125); la venta, su
  cierre y su reporte, **«QQ de venta»** (÷ sus libras por quintal). Solo
  cambian las etiquetas.
- **La diferencia de peso en lempiras** (Fernando, 2026-10-25): neto del
  comprador − neto local × el precio por libra de esa venta
  (`Sale#difference_amount`, `SaleSummary#difference_amount` en SQL); en
  «Nueva venta» bajo la diferencia en libras, al escribir el precio
  (`sale_builder_controller.js`), en el detalle de la venta («… lb menos:
  L … que no se cobraron») y en los resúmenes del día y de la temporada.
- **QQ sobrantes** (Fernando, 2026-11-16, `SaleSummary#quintal_gain`,
  `sales/_quintal_gain`): bajo las cifras de ventas del Resumen (hoy y la
  temporada), de la lista de ventas (sigue los filtros) y del cierre
  diario: el café vendido en **QQ de compra** (netas de la báscula local ÷
  125) contra **QQ de venta** (netas del comprador ÷ las libras por
  quintal de cada venta), los **QQ sobrantes** y su % (25 % al vender en
  quintales de 100 lb), las **libras sobrantes** (comprador − local) y el
  **dinero** de esos QQ al precio de cada venta, separado **por el tamaño
  del quintal** y **por el peso**, y lo que se habría cobrado en QQ de
  compra. Solo cuentan las ventas con báscula local en todas sus salidas.
  No es la ganancia (pregunta 34).
- **Liquidación del comprador** (Fernando, 2026-10-25): lo que el
  comprador dice que paga en su propia liquidación (`buyer_total`) y el
  motivo de la diferencia (`buyer_total_reason`, obligatorio si no
  coincide), desde el detalle de la venta (`sales/sale_settlements`, pide
  editar en `sales`, `SalePolicy#settle?`; auditado). Decisión de
  implementación, **pendiente de confirmar**: con liquidación, **lo que se
  cobra es lo de la liquidación** (`Sale#amount_due`: estado de cobro,
  saldo, recibos, por cobrar del comprador, del Inicio y de los reportes);
  no baja de lo ya cobrado y vacía vuelve al total de la venta. El total
  de la venta (café vendido) no cambia.
- **Cobro por abonos** (`SalePayment`), como las facturas: pendiente →
  cobro parcial → cobrada; contado = un abono por el total al crear la
  venta; cada cobro con recibo (original y copia). Registrar pide editar
  en `sales`.
- **Anular**: una venta **solo sin cobros** (con motivo, permiso de
  borrar); sus salidas quedan **libres** para otra venta y sus líneas
  quedan como registro. **Una venta no se edita y un cobro tampoco, para
  nadie salvo el usuario principal** (Fernando, 2026-11-18; del 2026-11-12
  al 18 un administrador la editaba, la anulaba con cobros y editaba
  cualquier cobro): para corregirla se quitan sus cobros, del último al
  primero, se anula y se registra de nuevo. **El usuario principal (id 1)
  edita la venta completa** (Fernando, 2026-11-30: «que el usuario uno
  pueda editar ventas y anticipos completamente»; «Editar venta», el mismo
  formulario de «Nueva venta» sin el cobro, `SalePolicy#update?`,
  `Sale#revise!`): fecha, precio, por libra o quintal, libras del quintal,
  documento, observaciones y salidas (quita, que quedan libres, o agrega
  otras del mismo comprador pesadas y sin vender, de un solo estado); se
  recalculan líneas, total y estado de cobro (`recalculate_weights!`) y,
  si lo cobrado pasa del nuevo total, sale el aviso de cobrado de más.
  Decisión de implementación, **pendiente de confirmar**: no cambia el
  comprador ni edita los cobros en dinero. Un cobro solo cambia de cuenta (Consolidación;
  `SalePayment#unchanged`). Las editadas antes pueden salir con el aviso
  de cobrado de más (`Sale#overpaid_amount`). Una
  salida se anula aparte, solo si no está en una venta activa: su café
  vuelve al inventario. Ninguna se borra.
- **Comprador** (`Buyer`): catálogo propio para empresas (nombre o razón
  social, tipo, RTN, contacto, teléfono, correo, dirección); se desactiva.
  No es una `Person`.
- Pantallas: Resumen (qué sigue, inventario, hoy y temporada), Salidas,
  Ventas, Inventario, Cierre diario (impreso) y Compradores (con
  pestañas). En vivo (`live_updates :sales`; las compras también avisan a
  `sales`). Inicio: QQ en inventario, por cobrar y pendientes (salidas en
  camino, sin vender, ventas por cobrar). Reportería: `ShipmentsReport`,
  `SalesReport`, `CoffeeStockReport` y los cobros en «Entradas y salidas»
  (para quien ve Comercialización).
- **Anticipos** (`BuyerAdvance`, Fernando, 2026-10-25; rehecho 2026-11-16)
  [CONFIRMADO]: dinero que adelanta **un comprador o un banco** (comprador
  de tipo «Banco», `Buyer::KINDS` `bank`), **sin intereses**. Entra a una
  cuenta al recibirlo (`MoneyMovements` `buyer_advances`, Ingresos) y se
  registra **sin venta** (Compradores → «Anticipos», `sales/buyer_advances
  #index`, con filtros, orden y totales; o desde la ficha del comprador).
  Después se **aplica a una o varias ventas por un % del anticipo o por
  una cantidad en lempiras** (Fernando, 2026-11-30: al escribir uno se
  llena el otro, `percent_amount_controller.js`; se guarda el que se
  escribió de último: en lempiras queda esa cantidad exacta y su % sale
  de ella, `BuyerAdvanceSale#requested_amount`; empieza en lo que debe la
  venta), como
  las facturas en un lote (`BuyerAdvanceSale`, `sales/buyer_advance_sales`,
  `advance_shares_controller.js`): desde el anticipo («Aplicar a ventas»)
  o desde la venta («Aplicar anticipo»). **Un anticipo paga solo las
  ventas de su comprador; el de un banco, las de cualquiera** (Fernando,
  2026-11-29: «que solo aparezcan los anticipos de ese comprador»,
  `BuyerAdvanceSale#same_buyer_or_bank`, `Buyer#bank?`); entre todas no pasa del 100 % (con lo
  devuelto) y no pasa de lo que la venta debe; todo junto o nada. Cada
  aplicación **crea el cobro «con anticipo»** de la venta (`SalePayment`
  `advance`, sin cuenta, no mueve dinero; solo existe con su aplicación).
  También se **devuelve en dinero** (`BuyerAdvanceRefund`: sale de la
  cuenta, `MoneyMovements` `buyer_advance_refunds`, `AccountBalance`; solo
  se quita la última). Queda **pendiente** mientras tenga saldo y
  **cancelado** cuando ventas y devoluciones lo cubren (`status`,
  `cancelled_on`); quitar una aplicación (o su cobro) o una devolución lo
  vuelve a pendiente. Aplicar pide editar en Ventas y ver Compradores
  (`BuyerAdvanceSalePolicy`; quitarla, como cualquier cobro, solo mientras
  su cobro es el último de la venta, para todos, Fernando 2026-11-18). «Nueva venta» y «Registrar cobro» ya no descuentan
  anticipos. Su detalle (`sales/buyer_advances#show`) muestra estado,
  aplicaciones (con las libras que equivalen, `Sale#pounds_for`),
  devoluciones y su recibo. **El usuario principal (id 1) edita el
  anticipo** (Fernando, 2026-11-30; «Editar anticipo», `BuyerAdvance#revise!`):
  fecha, monto, cuenta, forma de pago, documento, observaciones y
  comprador (otro solo si es banco o si sus ventas son de ese comprador);
  el monto no baja de lo aplicado más lo devuelto, lo aplicado se queda en
  lempiras y su % se recalcula, y el estado se actualiza. También
  **cambia lo aplicado a una venta** («Cambiar», en el anticipo y en el
  cobro de la venta, `BuyerAdvanceSale#revise!`): fecha y cantidad por %
  o lempiras, sin pasar de lo libre del anticipo ni de lo que debe la
  venta ni antes de la venta; su cobro «con anticipo» cambia con ella.
- **Insumos** (Fernando, 2026-11-12/13) [CONFIRMADO]: pestaña propia de
  Comercialización (`sales.supplies`; **el catálogo pasó de Préstamos a
  aquí**, y quien tenía permiso de Préstamos → Insumos lo recibió aquí,
  migración `RestructureSupplies`), con tres partes
  (`sales/supply_stocks/_tabs`): **Inventario y entradas**
  (`sales/supply_stocks#show`, `/sales/supplies`), **Por entregar**
  (`sales/supply_deliveries`), **Salidas** (`sales/supply_exits`) y
  **Catálogo de insumos**
  (`sales/supplies`, `/sales/supplies/catalog`).
  - **Una entrada** (`SupplyEntry`) es una factura del proveedor con **uno
    o varios insumos** (`SupplyEntryLine`: insumo, cantidad, costo;
    «Agregar otro insumo», «Nuevo insumo» desde el formulario,
    `supply_entry_controller.js`) y, opcional, **la foto o el PDF de la
    factura**, que queda como comprobante de su inversión. **Registra sola
    una inversión** de Control financiero por el total (la categoría, la
    cuenta y la forma de pago se eligen en la entrada); esa inversión no se
    edita ni se borra aparte (`ExpensePolicy#from_supply_entry?`): se quita
    la entrada y se va con ella, solo si lo que trajo no se entregó ya.
  - **Al crédito** (Fernando, 2026-12-17: cuentas por pagar completas):
    casilla «Al crédito» en la entrada (`supply_credit_controller.js`):
    no pide forma de pago, cuenta ni factura, **no registra inversión ni
    mueve dinero** (`expense_id` vacío); guarda la categoría de la
    inversión en la entrada (`finance_category_id`). El interés se elige
    en la entrada: **sin intereses, mensual, anual o una sola vez**
    (`credit_interest`, `interest_rate`). `SupplyCreditBalance`: interés
    simple por día sobre el capital que se debe, mensual ÷ 30 y **anual ÷
    360** (Fernando, 2026-12-17: «por ahora»); una sola
    vez = total × tasa, desde la entrada. **Cada pago al proveedor**
    (`SupplyCreditPayment`, `sales/supply_credit_payments`, desde el
    detalle) va primero al interés y luego al capital, nunca más de lo que
    se debe, en orden de fecha, y **registra su propia inversión** desde la
    cuenta elegida (no se edita ni borra aparte); solo se quita el último,
    con su inversión. Pagada completa: `paid_off_on`. Una entrada con pagos
    no se quita. El Inicio suma lo que se debe en «Lo que debes»
    («Insumos al crédito por pagar», `SupplyEntry.credit_owed`).
  - **Proveedores de crédito** (cliente, 2026-12-18: «un catálogo
    específico para ese tipo de créditos», Agrocomercial Gaitán y
    Agrocomercial Santa Fe, sembrados por la migración sin interés):
    Insumos → «Proveedores de crédito» (`CreditSupplier`,
    `sales/credit_suppliers`, permiso de Insumos; se desactiva, no se
    borra). Cada uno guarda el interés que cobra de costumbre (opcional,
    «Sin definir»). La entrada al crédito elige uno (opcional,
    `credit_supplier_id`) y **propone su interés**, que se puede cambiar
    (`supply_credit_controller.js#applySupplier`); pagada al contado se
    borra. **Por confirmar**: «por insumo» del cliente: si el interés
    cambia según el insumo, no solo según el proveedor.
  - **Los préstamos pueden prestar aunque no haya** (Fernando, 2026-11-13):
    cada insumo del préstamo queda **«Por entregar»** hasta que **un
    administrador lo marca entregado** (`LoanSupply#delivered_on`,
    `delivered_by`; desde el detalle del préstamo o «Por entregar», y se
    puede deshacer); **no se entrega lo que no hay en bodega**. El interés
    corre desde la fecha del préstamo, como siempre.
  - Cifras por insumo (`SupplyStock`): entró, prestado, entregado, **por
    entregar**, **en bodega** (entró − entregado) y **disponible** (entró −
    prestado: **puede quedar en negativo**; un clic en él o en «Por
    entregar» abre a quién se le debe). «Nuevo préstamo» dice lo disponible
    de cada insumo y **avisa, sin impedir guardar, la línea que presta más
    de lo disponible** (sumando las líneas del mismo insumo; al editar, lo
    que el préstamo ya prestaba cuenta como disponible): cuántos no se
    podrán entregar hasta que entren más (`loan_composition_controller.js`,
    `LoansHelper#loan_supplies_data`; Fernando, 2026-11-13).
  - **Salidas sin préstamo** (`SupplyExit`, Fernando, 2026-11-14:
    «registrar una salida de inventario, como que lo vendan por aparte»)
    [CONFIRMADO: venta a una persona del sistema que registra el ingreso, o
    uso del negocio sin dinero]. Un insumo por salida, cantidad y fecha;
    **nunca más de lo que hay en bodega**. La venta pide la persona
    (buscador, `PickerSearchPolicy#people?` también para quien edita
    Insumos), precio por unidad (empieza en el del catálogo), forma de pago
    y **cuenta obligatoria**; total = cantidad × precio. Su dinero entra a
    la cuenta (`AccountBalance`, `MoneyMovements` `supply_sales`, Ingresos).
    Baja «En bodega» y «Disponible» (columna «Salió sin préstamo»). Se
    registran o se quitan (vuelve a la bodega), no se editan; pasan a la
    principal al fusionar personas. `supply_exit_controller.js` (muestra u
    oculta lo de la venta, precio, en bodega, total). **Varios insumos por salida** (Fernando, 2026-11-16), como una
    entrada: líneas `SupplyExitLine` (insumo, cantidad y, en una venta,
    precio y monto) con «Agregar otro insumo»; nunca más de lo que hay en
    bodega sumando las líneas del mismo insumo; total = suma de las líneas.
  - **Combustible de la empresa** (Fernando, 2026-11-22) [CONFIRMADO: como
    insumo con inventario; el despacho va al vehículo y a la compra; litros
    por día y por vehículo, lo que queda y el costo; el aceite igual]: la
    casilla **«De la empresa»** del catálogo (`Supply#business_use`) lo
    saca de los préstamos (`Supply.lendable`, `LoanSupply` lo rechaza). Entra
    con las entradas de siempre. Cada **despacho** es una salida «Uso del
    negocio» con su **vehículo** (obligatorio si lleva un insumo de la
    empresa) y, opcional, **la compra** a la que fue: solo las de **ese
    día con vehículo** (Fernando, 2026-11-23; toma su vehículo); sin compra,
    queda como lo despachado ese día. Su **costo** (al costo promedio)
    sale en el formulario, en su detalle y en «Combustible del día». «Nueva compra» lleva el **vehículo** que fue
    por el café (opcional, los del negocio primero), y su detalle dice lo
    despachado para ella. Insumos → **«Combustible»**
    (`sales/fuel_dispatches#show`, `FuelDispatchFilter`, permiso de
    Insumos): lo que queda en bodega, lo despachado en el período (este mes
    por defecto), su costo y tablas por día y por vehículo. **El costo es lo
    despachado al costo promedio de todo lo que ha entrado de ese insumo**
    (`Supply.average_costs`; CONFIRMADO por Fernando el 2026-11-22).
    **«Despachar combustible»** (Fernando, 2026-12-18: «mejorar el proceso
    de despacho de combustible para que sea más intuitivo»):
    `sales/fuel_dispatches#new/create`, su propio formulario en tres pasos
    (1. el vehículo, tarjetas con su último despacho; 2. una cantidad por
    insumo «De la empresa» con lo que hay en bodega, apagada si no hay, y
    el costo; 3. el día y, solo si ese vehículo fue por café ese día, la
    compra). Guarda la misma salida «Uso del negocio» (`SupplyExit`): las
    reglas son las del modelo; las cantidades vacías no se guardan.
    `fuel_dispatch_controller.js` lleva el cursor a la cantidad del insumo
    del último despacho del vehículo (`SupplyExit.last_dispatches`). Se abre
    desde «Combustible», «Combustible del día» (con su día), el detalle de
    una compra con vehículo (con su vehículo, día y compra) y un aviso en
    «Registrar salida de insumos». «Combustible» lista cada despacho del
    período con «Abrir»; su detalle se titula «Despacho de combustible».
  - **Combustible en el costo de las salidas** (clienta, 2026-12-21: «se
    suman al costo de cada salida»; Fernando, el mismo día: «se reparte
    entre las salidas del día por libras», solo los despachos, desde ese
    día): `ShipmentFuel` reparte el costo de cada despacho
    (`SupplyExit.dispatches`, `#use_cost`) entre las salidas activas que
    salieron ese día, por sus libras netas (`stock_net_weight`); la última
    toma los centavos del redondeo. Un día sin salidas queda como gasto
    general. Antes de `ShipmentFuel::STARTS_ON` (2026-12-21) nada cambia.
    No se guarda: se calcula. Sale en «Gastos de la salida» («Combustible
    del día») y suma al costo (`ShipmentCostSummary#fuel`, compartido entre
    las partes de una venta en partes); el detalle del despacho dice a qué
    salidas fue. `spec/requests/sales/shipment_fuel_spec.rb`.
  - Solo cuentan los préstamos desde el día en que empezó el inventario
    (`SiteSetting#supply_stock_starts_on`, `SupplyStock.starts_on`); los
    de antes quedaron entregados con su préstamo (migración) y uno nuevo
    con fecha anterior nace entregado. Nada se guarda: `SupplyStock` lo
    calcula.
- **Contratos con exportador** (aplicar libras a contratos en orden):
  **no se construyen**, siguen abiertos.
