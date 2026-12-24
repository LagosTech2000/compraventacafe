# Compra de café (`trading`)

Reglas generales (permisos, formularios, listas, «todo debe cuadrar») en el CLAUDE.md raíz y en `app/policies`, `app/views`, `app/models`. Los modelos de este módulo están en `app/models/` (carpeta plana).

En la interfaz el módulo se llama **«Compra de café»**: las ventas irán en
un módulo aparte, más adelante (Fernando, 2026-10-11). Solo cambiaron los
textos; la clave y el código siguen siendo `trading`.

- **Cálculo de la compra** (`PurchaseCalculation`) [CONFIRMADO, Fernando,
  2026-10-10]. Tara de la macro del cliente: 1 lb por saco de 165 lb,
  redondeado hacia arriba. Después, según el estado del café:
  - Pergamino húmedo y seco: `(bruto − tara) × (1 − humedad%) × (1 − daño%)`.
    El daño es un porcentaje que se resta al peso neto (suele ser 2–2.5 %).
  - Uva: `(bruto − tara) × rendimiento`. No lleva humedad ni daño.
  - Quintales (QQ) = peso neto ÷ 125. Total = peso neto × precio por libra.
  - **Restado por daño** (pergamino): `damage_weight` = (bruto − tara) ×
    (1 − humedad%) × daño%, y `damage_amount` = esas libras × precio por
    libra. Se guardan en la compra y se muestran en el formulario, el
    detalle y «Facturar compras» (Fernando, 2026-10-12). En uva quedan
    vacíos. **La factura no lleva lo restado por daño** (Fernando:
    los lempiras salieron el 2026-10-24 y las libras el 2026-10-30), solo
    el % y los tipos de daño; las libras siguen en la compra, en
    «Facturar compras» y en el reporte de Compras (columnas «Daño» y
    «Restado por daño (lb)», su suma y su cifra).
  - **Tipo de daño** (Fernando, 2026-10-24) [CONFIRMADO]: con daño mayor
    a 0, «Nueva compra» pide **al menos uno** de amarillo, broca, verde,
    pulpa o pelado (`Purchase#damage_types`, casillas que salen al
    escribir el daño; `purchase_calculator_controller.js` avisa). Sale en
    el detalle y en la factura. Las compras de antes sin tipo se pueden
    anular; al cambiarles el daño lo piden.
- **Café corriente** (Fernando, 2026-11-12) [CONFIRMADO]: casilla en
  «Nueva compra» **solo para pergamino húmedo** (`Purchase#common_coffee`;
  en otro estado se borra, en el formulario y en el servidor). Sale junto al
  estado («Pergamino húmedo · Café corriente», `Purchase#coffee_label`) en
  el detalle y las listas. **La retención es la suma de los QQ de la
  temporada de cada productor, y el café corriente no suma a esos QQ**
  (Fernando, 2026-11-12): los **QQ de temporada del productor** ya lo
  dejan fuera (`ProducerProfile#season_quintals`, «QQ de todas las
  temporadas», por mes; lista de Productores y su orden; fichas de «Nueva
  compra» y «Nuevo préstamo»; reporte de Productores) y el café corriente
  sale **aparte, también por temporada** («QQ de café corriente»,
  `season_common_quintals`, columna en «Por temporada», en la lista y en el
  reporte). Compras, inventario, facturas y totales en lempiras siguen
  contando todo.
- **Comprobante de retención** (Fernando, 2026-12-24) [CONFIRMADO]: el
  impreso que se le entrega al productor al final de la temporada
  (`RetentionReceipt`, pestaña «Retención» de su ficha,
  `trading/retention_receipts`). El «Comprobante de compra de café» del
  IHCAFE fue **solo referencia** de qué datos lleva: el nuestro va con el
  encabezado y el número propio del negocio, nunca con el nombre, el rango
  ni la numeración del IHCAFE. Quintales = los de la temporada sin café
  corriente; **el precio por quintal se escribe al hacerlo**; los dos
  quedan guardados. Lleva la clave IHCAFE del negocio y la licencia de
  operación **de esa temporada** (`SiteSetting#operating_license`). Un dato
  vacío sale como línea para llenarlo a mano, y «Llenar datos» lo
  completa en una ventana encima, sin perder lo escrito
  (`RetentionDetails`, `trading/retention_details`: lo del productor pide
  editar Productores; lo del negocio, ser administrador). **Solo es papel**: no mueve
  dinero, inventario ni QQ. Decisiones de implementación, **por
  confirmar**: uno por productor y temporada; no se edita, lo anula un
  administrador con motivo; cuenta las compras de todos los usuarios; lo
  hace quien puede crear en Productores. La **compra** de la retención por
  los dueños sigue abierta (CLAUDE.md raíz).
- **Forma de pesar** (`Purchase#weight_mode`) [CONFIRMADO, Fernando,
  2026-10-10]: `single` (peso bruto directo; sacos = bruto ÷ 165 y tara como
  arriba) o `weighings` (por pesadas, `PurchaseWeighing`: peso + sacos
  contados, enteros). Por pesadas, el bruto y los sacos son la suma (el
  bruto no se escribe, el campo queda de solo lectura) y la **tara = 1 lb ×
  sacos contados**. Al volver a peso directo se borran las pesadas.
- Se guarda el resultado en la compra y **solo se recalcula si cambia una
  entrada** (`Purchase::CALCULATION_INPUTS`), para que el histórico no cambie
  si la regla cambia. `purchase_calculator_controller.js` lo replica solo
  como vista previa; el servidor manda.
- **Avisos de valores raros** (Fernando, 2026-10-25,
  `unusual_values_controller.js`): «Nueva compra» avisa debajo del campo,
  **sin impedir guardar**, si la humedad o el rendimiento se alejan más de
  `PurchaseDefaults::UNUSUAL_PERCENT` (30 %, **pendiente de confirmar**) de
  su valor inicial, o el precio de ese tanto del promedio de hoy para ese
  estado (`Purchase.average_prices_on`; sin compras de ese estado hoy, no
  compara).
- Valores iniciales (`PurchaseDefaults`), todos editables: humedad 51 % en
  pergamino húmedo y 12 % en seco, daño 0 %, rendimiento 0.186 en uva. El
  daño vacío cuenta como 0 % (vista previa y servidor). Con datos
  incompletos la vista previa sigue mostrando sacos y tara. Al
  cambiar el estado en el formulario se ponen los del nuevo estado y se
  ocultan los campos que no aplican. Al cambiar de productor, la zona pasa a
  la del nuevo productor.
- **Temporada** (`Season`) [CONFIRMADO]: empieza cada 1 de septiembre y
  lleva el año en que empieza (la 2026 va del 2026-09-01 al 2027-08-31).
  Cada compra guarda su `season_year`, calculado de la fecha de compra.
  **En pantalla, impresos y reportes se llama con sus dos años**:
  «Temporada 2026-2027» (`Season#label`, Fernando, 2026-10-13); el número
  guardado y los parámetros (`season_year=2026`) siguen siendo el año en
  que empieza.
  Compras y facturas se filtran por temporada (solo las que tienen compras;
  una factura cae en la temporada de sus compras). Elegir una temporada
  borra las fechas del filtro (`season_filter_controller.js`).
- **Fecha y hora de la compra** (`purchased_at`): el formulario empieza con
  la hora actual y es editable. Toda pantalla e impreso la muestra con hora.
  Los filtros por fecha y el cierre diario cubren el día completo en hora de
  Tegucigalpa (`Purchase.on`, que acepta una fecha o un rango).
- **Anular compra** [CONFIRMADO]: una compra sin facturar se anula (no se
  borra) con el permiso de borrar (`PurchasePolicy#void?`). Queda registrada
  con quién y cuándo, pero sale de listas, totales, cierre diario y
  facturación (`Purchase.active`; `uninvoiced` ya la excluye). No se edita,
  no se borra y no se puede deshacer.
- **Filtro «Estado»** en Compras (también en la pestaña de un productor) y
  en Facturas (Fernando, 2026-11-13; **la casilla «Mostrar anuladas» se
  quitó**): sin elegir, todas menos las anuladas; compras: sin facturar,
  facturada pendiente de pago, con pago parcial o cancelada, anuladas o
  **todos los estados, con anuladas** (`Purchase.with_status`,
  `Purchase::STATUSES`); facturas: sus estados de pago, anuladas o todos
  (`Invoice::LIST_STATUSES` con `all`).
- **Carrero obligatorio de elegir** (Fernando, 2026-11-13): en «Nueva
  compra» el carrero empieza sin elegir y hay que escoger uno o «Sin
  carrero» (`Purchase#hauler_choice`, `NO_HAULER`; solo lo pide el
  formulario).
- **El buscador de productor** de «Nueva compra» (y el de persona de «Nuevo
  préstamo» y los demás buscadores de personas, si tiene zona) muestra en la lista la
  zona después de la identidad; al elegirlo, el campo no la lleva
  (`PickerSearch.data` `hint`, Fernando, 2026-11-13).
- **Clave IHCAFE** del productor (`ihcafe_code`) [CONFIRMADO, Fernando,
  2026-10-12]: `XX-XX-XXXXX`, letras o números, **opcional y única**, para
  todos los tipos de productor. Se busca en la lista de productores.
- La página del productor (`ProducerProfile`) tiene cifras fijas (QQ,
  compras, total y precio promedio por libra de la temporada, QQ de todas,
  deuda en préstamos si se ven préstamos), una columna lateral (ficha con
  clave y datos de contacto, «Pendiente»: sin facturar y facturas por
  pagar, y préstamos con su score) y pestañas: resumen (QQ por temporada y
  por mes, estados del café, últimas compras), compras y facturas. El
  precio promedio es total ÷ libras netas; no es una regla de negocio.
- Las tablas de compras y facturas aceptan `show_producer: false` para no
  repetir el productor en su propia página.
- En "Facturar compras" se puede anular una compra o registrar una nueva para
  ese productor en un modal; al guardar, la lista se refresca.
- **Fincas de productores** [CONFIRMADO, Fernando, 2026-10-12]: van en la
  misma tabla `Farm` que las fincas del negocio, con `producer_id`. Cada
  productor tiene las suyas: un nombre se busca **solo entre las fincas de
  ese productor**, sin importar mayúsculas ni espacios; si existe se usa,
  si no se crea (`Farm.for_producer`; en el formulario del productor se
  escriben varias, `Producer#new_farm_names`). En el formulario de la finca
  se elige su productor con el buscador (vacío = del negocio); el dueño
  queda fijo cuando la finca tiene compras o planillas
  (`Farm#owner_locked?`). Nombres únicos entre las del negocio y, aparte, entre las de
  cada productor (dos productores pueden tener «Finca El Paraíso»). En el formulario del
  productor, sus fincas van en un desplegable con «Agregar finca», que pide
  el nombre en una ventanita y la agrega como «(nueva)» hasta guardar
  (`farm_adder_controller.js`, Fernando 2026-10-13). La
  compra puede llevar una finca de su productor (**opcional**,
  `Purchase#farm`), elegida en un desplegable que solo muestra las fincas
  del productor elegido (`producer_farms_controller.js`). El texto viejo
  `producers.farm_name` se convirtió en fincas y se asignó a sus compras
  (`ProducerFarmBackfill`, migración `AssignFarmsToProducers`). En el
  módulo Fincas aparecen con su dueño («Finca X · Ana Zelaya»).
- La factura lleva al pie **dos firmas**: la del cliente (el productor,
  con su nombre debajo) y la del comprador de café (Fernando, 2026-10-16).
  **La del cliente va solo en la copia** (Fernando, 2026-10-30: «la copia
  lleva firma del cliente, y la original no»); la del comprador, en las dos.
- La factura muestra los **QQ** de cada compra y del total
  (`Invoice#quintals` = neto ÷ 125), también en su lista (Fernando,
  2026-10-13).
- Una factura agrupa compras sin facturar **del mismo productor**
  (`InvoiceIssuer`, con bloqueo de filas). Número correlativo con bloqueo
  consultivo (`Invoice::NUMBERING_LOCK_KEY`), mostrado con 4 dígitos.
- **Una factura, sus compras y sus abonos no se editan, para nadie**
  (Fernando, 2026-11-18: «que no se pueda editar facturas ya canceladas, ni
  ventas, ni compras»; del 2026-11-12 al 18 un administrador editaba la
  factura, sus compras y cualquier abono). Una compra facturada no se edita
  ni se borra (`PurchasePolicy`; en el modelo, `Purchase#invoiced_unchanged`
  sobre `INVOICED_LOCKED`: pesos, dinero, fecha y bodega; su finca,
  observaciones o una fusión de personas sí cambian, y una tarea de
  Mantenimiento de datos también). Un abono solo cambia de cuenta
  (`InvoicePayment#unchanged`) y solo se quita el último. Una factura no
  se borra.
  - **Corregir = anular** (`Invoice#void!`, `trading/invoice_voids`,
    **solo administradores**, con motivo) **cuando nada posterior depende
    de ella** (`Invoice#void_blockers`, que la ventana muestra antes y
    apaga el botón): sin abonos (se quitan antes, del último al primero),
    sin pago con café y sin un lote suyo que ya salió en una salida o un
    proceso. **Sus compras quedan anuladas** (su café sale del inventario)
    y sale de sus lotes libres; se registran de nuevo. Conserva su número,
    queda como registro y sale de listas y totales (`Invoice.active`;
    `unpaid` y `with_payment_status` ya la dejan fuera); en Facturas se ve
    con el estado «Anulada» (`Invoice::LIST_STATUSES`).
  - Las editadas antes pueden salir con el aviso **«Pagado de más»**
    (`Invoice#overpaid_amount`).
- **Precio al facturar** (cliente, 2026-12-18, encuesta del Centro de
  control): una compra se guarda **sin precio** («Por definir»,
  `price_per_pound` vacío, total 0; `Purchase.unpriced`/`priced`,
  `price_pending_tag`). En «Facturar compras» un **precio por libra de la
  factura** se pone en todas las marcadas y cada una se puede cambiar
  (`invoice_prices_controller.js`, `invoice[prices][id]`,
  `InvoiceIssuer#price`); **ninguna se factura sin precio** (todo o
  nada). Un precio nuevo no deja el total por debajo de lo abonado con
  café (`below_loan_payments`). Los promedios de precio cuentan solo las
  libras con precio. Tareas pendientes dice cuántas sin facturar están
  «con precio por definir». Una compra con precio sigue igual.
- **Revisar antes de pagar** (cliente, 2026-12-18; en todas las pantallas de dinero desde el 2026-12-21, ver `app/views/CLAUDE.md`; ver la cuenta antes y
  después): al guardar un abono a factura, un pago a carrero, «Facturar
  compras» con pago o «Guardar, facturar y pagar», una ventana dice la
  cuenta, su saldo ahora y después, y lo que queda del documento;
  «Confirmar y guardar» guarda (`payment_review_controller.js`,
  `shared/_payment_review`). Anular facturas ya era solo de
  administradores.
- **Productor sin DNI** (cliente, 2026-12-18: solo aviso): «Facturar
  compras» avisa y ofrece «Poner el DNI»; no bloquea.
- **«Guardar, facturar y pagar»** (Fernando, 2026-11-18: compran, facturan
  y pagan al instante): en «Nueva compra», junto a «Crear Compra» (que va
  primero: Enter nunca paga), para quien puede facturar. Con la forma de
  pago y la cuenta de «Facturar y pagar ahora», guarda la compra, su
  factura y un pago por todo, juntos o nada (`InvoiceIssuer`,
  `PurchasesController#save_invoiced_and_paid`, botón `settle_now`). Quien
  va a abonar préstamos con ese café usa «Crear Compra» (una factura
  pagada ya no abona).
- **Abono o pago de una factura** (Fernando, 2026-11-15): mientras deja
  saldo se llama «abono» («Abono a la factura de compra de café 0012»,
  «Registrar abono», «Recibo de abono»); el que cancela la factura completa,
  «pago» («Pago de la factura…», «Registrar pago», «Pago registrado: la
  factura quedó cancelada», «Recibo de pago»). El formulario cambia al
  escribir el monto (`payment_kind_controller.js`).
- **Pago de facturas por abonos** [CONFIRMADO, Fernando, 2026-10-12, por
  observación del cliente: «parte en efectivo y otra pendiente de pago»]:
  una factura se paga con uno o más abonos (`InvoicePayment`: monto, fecha,
  forma de pago, quién registró), cada uno con su recibo imprimible
  (original y copia). Sin abonos está **pendiente**, con abonos que no
  cubren el total a pagar está en **pago parcial** y al cubrirlo pasa a
  **cancelada** (`Invoice#refresh_payment_status!`, que también guarda la
  fecha de pago y la forma: vacía si se usaron varias, «Varias formas»).
  Al facturar se elige pendiente, cancelada o pago parcial con el monto
  pagado (`InvoiceIssuer`, todo o nada). Registrar un abono pide editar en
  `trading`; quitarlo, borrar (`InvoicePaymentPolicy`). Las facturas
  canceladas de antes se migraron a un abono por su total. Reglas
  **confirmadas** (Fernando, 2026-10-25): un abono no pasa del saldo
  ni va antes de la fecha de la factura o del último abono; solo se quita el
  último; el pago con café de una compra facturada solo toma lo que la
  factura todavía debe (`Purchase#available_for_loans`).
- **Cierre diario por estado de pago** (Fernando, 2026-10-14: «que tome en
  cuenta las facturas sin pagar, pagadas e igual las parcialmente
  pagadas»): el dinero del día se separa en **canceladas, con pago
  parcial, pendientes de pago y sin facturar** (`PurchaseSummary::
  PAYMENT_STATES`, `payment_states`), con una barra y, por estado, monto,
  compras y parte del total (`trading/_payment_states`, también en el
  Resumen y en Compras). «Con pago parcial» dice lo abonado y lo que falta
  de sus facturas (`partial_paid`, `partial_balance`: de la factura
  completa, aunque tenga compras de otros días), y el cierre lista esas
  facturas (`DailyClose#partial_invoices`). «Compras del día» y el impreso
  agrupan por los cuatro estados.
- **Cierre diario por productor** [CONFIRMADO, Fernando, 2026-10-12, por
  observación del cliente: «detallar a diario la compra de café de cada
  productor»]: el cierre diario tiene la sección «Por productor»
  (`DailyClose#by_producer`): lo que vendió cada uno ese día, el que más
  vendió primero, con su dinero en facturas canceladas, sin cancelar y sin
  facturar, desplegable con sus compras; también en el impreso. En
  Reportería, el sugerido «Compras de hoy por productor».
- **Ciclo de vida guiado** (`TradingLifecycle`, `shared/_lifecycle`; el
  préstamo tiene el suyo, `LoanLifecycle`): compra registrada →
  facturada → cancelada (pagada), como el flujo que describe el cliente. El
  parcial `trading/_lifecycle` muestra los pasos y el botón del siguiente paso
  en el detalle de compra, el de factura y al facturar. El Resumen del módulo
  tiene el panel "Qué sigue" con el trabajo pendiente de cada paso. La
  retención de fin de temporada no es un paso de la compra: tiene su comprobante.
- **Pago a carreros en efectivo** (cliente, 2026-12-18: al final de la
  temporada o en abonos, en efectivo): «Pagar al carrero» empieza en
  efectivo con su cuenta por defecto.
- **Carreros** (`Hauler`, Fernando, 2026-10-16): gente que conoce
  productores con café listo, lo trae con los carros del negocio y lo pesa
  a cuenta del productor. Es un **rol de `Person`** (casilla «Carrero» en
  todo formulario de persona; agregarlo o quitarlo pide crear en
  `trading`), aparte del tipo de productor «Intermediario»
  (`intermediary`; antes se llamaba «Carrero (intermediario)», Fernando
  2026-10-16). **Precio por libra neta obligatorio al crearlo**, editable
  (`trading/haulers`; Fernando, 2026-10-24: «quitar comisión de los
  carreros y poner precio por libra neta nada más»). La compra puede
  llevar su carrero (**opcional**, `Purchase#hauler`) y guarda el precio
  **de ese día** (`hauler_price_per_pound`; cambiar el precio solo cuenta
  para compras nuevas; otro carrero en la compra toma el del nuevo).
  **Comisión = libras netas × precio por libra** (`Hauler.commission`),
  redondeada al centavo; `hauler_commission_controller.js` la muestra como
  vista previa en «Nueva compra». **Ya no hay cálculo por latas**
  (Fernando, 2026-10-28: «todo será por el precio establecido por libra
  neta»): las carreadas que todavía iban por latas pasaron a **L 1 por
  libra neta** (migración `PriceOldCarreadasPerPound`, cada una auditada
  como cambio del sistema) y se quitaron sus columnas. **La paga
  el negocio, aparte**: no cambia la factura ni lo que se le paga al
  productor. Se le paga **por saldo acumulado** (comisiones de sus compras
  activas − pagos): cada pago (`HaulerPayment`, pide editar en `trading`)
  tiene su recibo imprimible, original y copia en hojas separadas, y
  guarda el saldo que quedó (`balance_after`) para que el recibo no
  cambie. Salen en «Entradas y salidas de dinero». Reglas
  **confirmadas** (Fernando, 2026-10-25): un pago no pasa del saldo
  ni va antes del último; solo se quita el último; una compra no se anula,
  borra ni cambia de carrero o de peso si eso deja al carrero debiendo lo
  ya pagado; un carrero desactivado no se elige en compras nuevas. Al
  fusionar dos carreros, compras y pagos pasan al que queda.
- **Nueva compra, alrededor del productor** (Fernando, 2026-10-18):
  - **Datos que le faltan a la finca** elegida (extensión, dirección,
    ubicación: `Farm#missing_fields`), con «Completar datos de la finca»
    en un modal sin perder la compra (`farm_gaps_controller.js`,
    `farm:updated`). El botón sale a quien puede editar la finca (Fincas o
    Administración → Fincas); los demás solo ven el aviso.
  - **Un productor sin zona toma la zona de la compra** al registrarla
    (`Purchase#give_zone_to_producer`, en la misma transacción y auditado
    como cambio de la persona); nunca se reemplaza una zona que ya tiene,
    ni al editar una compra. El aviso lo dice («… no tenía zona: quedó en
    …»).
  - «**Nuevo carrero**» junto al campo del carrero (`hauler:created`, que
    trae su porcentaje y precio de la lata).
  - **La ficha del productor** al lado (`trading/producer_cards#show`,
    `record_card_controller.js`): café de la temporada, lo pendiente y, si
    ve Préstamos, lo que debe.
- **Datos que le faltan al productor** (Fernando, 2026-10-12): en «Nueva
  compra», al elegir productor sale un aviso con lo que tiene vacío (DNI,
  RTN, teléfono, correo, zona, dirección, clave IHCAFE:
  `Producer#missing_fields`) y «Completar datos», que abre su formulario
  en un modal sin perder la compra (`producer:updated` actualiza el aviso,
  el nombre y la zona; `producer_gaps_controller.js`). Solo avisa: ninguno
  es obligatorio.
- `bin/rails demo:seed` carga datos **ficticios** (nunca datos reales del
  Excel del cliente).
