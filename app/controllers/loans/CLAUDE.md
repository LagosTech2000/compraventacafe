# Préstamos (`loans`) — fase 1

Reglas generales (permisos, formularios, listas, «todo debe cuadrar») en el CLAUDE.md raíz y en `app/policies`, `app/views`, `app/models`. Los modelos de este módulo están en `app/models/` (carpeta plana).

Reglas decididas por Fernando el 2026-09-28 [CONFIRMADO]:

- Se le presta a **cualquier `Person`** (cliente, colaborador, productor…).
  La persona se elige con el buscador `record_picker_controller.js` y se puede
  crear desde el formulario (`person:created`).
- **Interés simple con tasa mensual definida en cada préstamo**
  (`monthly_interest_rate`; puede ser 0). Corre por día sobre el **capital
  pendiente**: `capital × tasa × días ÷ 30` (`LoanBalance`).
- Un abono paga **primero el interés acumulado** y lo que sobra baja el
  capital. Cada abono guarda su reparto (`interest_amount`,
  `principal_amount`) para que el histórico no cambie si la regla cambia.
- Después de la fecha límite el interés sigue con la misma tasa; **no hay
  recargo por mora** [CONFIRMADO, Fernando, 2026-10-25: el cliente no
  recarga por mora].
- Los abonos van en orden de fecha y no superan lo que se debe a esa fecha.
  Al quedar en cero, el préstamo se marca pagado (`paid_off_on`).
- Un préstamo con abonos no se edita ni se borra; un abono no se edita y
  **solo se quita el último** (`LoanPolicy`, `LoanPaymentPolicy`).
- **Score de pago** (`PayerScore`): préstamos pagados completos hasta su
  fecha límite ÷ préstamos ya pagados o vencidos × 100. 85+ Excelente, 70+
  Bueno, 50+ Regular, menos Riesgo; sin préstamos que cuenten, "Sin historial".
- `CreditAccount` arma el estado de cuenta de una persona: totales, sus
  préstamos con saldo a hoy, historial de préstamos y abonos, y score.
- **Insumos** (`Supply`) [CONFIRMADO, Fernando, 2026-10-10]: catálogo del
  módulo (desde 2026-11-13 en Comercialización → Insumos → Catálogo) con
  nombre, unidad y precio predeterminado.
  No se borran: se desactivan y dejan de salir al prestar.
- **Préstamos mixtos** [CONFIRMADO]: un préstamo lleva efectivo
  (`cash_amount`, puede ser 0) y líneas de insumos (`LoanSupply`: cantidad ×
  precio unitario). El precio empieza en el predeterminado, se puede cambiar
  y se guarda en la línea. **Capital = efectivo + valor de los insumos**, y
  el interés corre sobre todo el capital. El efectivo vacío cuenta como 0
  (el formulario muestra `0.00` solo como placeholder). El capital no se escribe: lo
  calcula `Loan` (`loan_composition_controller.js` es solo vista previa).
- **Pago con café** [Fernando delegó la regla, 2026-10-10; diseño
  propuesto, CONFIRMADO por Fernando el 2026-10-25]: desde el detalle de una compra se
  abonan o saldan los préstamos de la persona del productor
  (`PurchaseLoanSettlement`, pantalla `trading/loan_settlements`). Reglas:
  - Cada abono es un `LoanPayment` normal con forma de pago "Con café" y
    `purchase_id`, **sin cuenta** (no entra dinero: la factura paga menos;
    Fernando, 2026-11-23): paga interés primero y luego capital, y salda el préstamo
    si cubre todo a esa fecha. Fecha del abono: hoy por defecto, editable.
  - La suma de abonos de una compra no pasa del total de la compra. Se puede
    abonar mientras la compra no esté anulada ni su factura pagada.
  - Todos los abonos de una vez se guardan o ninguno (transacción, bloqueo
    de la compra).
  - Una compra con abonos no se edita, anula ni borra; para cambiarla se
    quita el abono (solo el último de cada préstamo, regla existente).
  - La factura muestra el total de compras, cada abono restado y el **total
    a pagar** al productor. El total de la factura (café comprado) no cambia.
  - Requiere crear en `loans` y ver en `trading`
    (`PurchaseLoanSettlementPolicy`). Sin permiso de préstamos, la compra no
    muestra deudas.
- **Abonar con facturas** (clienta, 2026-12-21: «que se pueda abonar a un
  préstamo de un productor con una factura pendiente de cobro»; Fernando:
  por compra, cantidad o %, recíproco): el mismo pago con café, al revés:
  un préstamo, varias compras (`LoanInvoiceSettlement`,
  `loans/invoice_settlements`, `invoice_settlement_controller.js` y
  `percent_amount_controller.js`). Desde el préstamo («Abonar con
  facturas») salen todas las facturas por pagar de la persona; desde la
  factura («Abonar al préstamo N», uno por préstamo que debe), solo sus
  compras. Por compra se marca y se escribe el % **del total de la
  compra** o los lempiras (uno llena el otro; por %, redondeado al
  centavo, y si pasa lo disponible solo por el redondeo toma lo
  disponible). Las reglas del pago con café siguen: no pasa de lo
  disponible de cada compra, las de una factura no pasan de lo que le
  falta pagar, todo junto no pasa de lo que debe el préstamo a la fecha,
  todo o nada, sin cuenta. Cada abono sale en el préstamo, la compra y la
  factura, como cualquier pago con café. Pide lo mismo que
  `PurchaseLoanSettlementPolicy` (`LoanInvoiceSettlementPolicy`).

- **Etapas del préstamo** (Fernando, 2026-10-18, como las de la compra):
  préstamo entregado → con abonos → pagado (`LoanLifecycle`, de sus
  abonos y `paid_off_on`), con lo que debe hoy, «Registrar abono» y, si
  pasó la fecha límite, el aviso de vencido. Vencido no es una etapa.
- **Datos que le faltan a la persona** (`Person#missing_fields`, Fernando,
  2026-10-18): Nuevo préstamo y el empleado de planilla avisan, bajo el
  buscador, lo que la persona tiene vacío, con «Completar datos» en un
  modal (`shared/_person_gaps`, `record_gaps_controller.js`,
  `person:updated`); la ficha del préstamo se recarga. Solo avisa.
- **Préstamo tipo intermediario** (Fernando, 2026-10-24) [CONFIRMADO]: la
  casilla «Préstamo tipo intermediario: los primeros 10 días no generan
  interés» (`Loan#interest_grace`) se le puede dar **a cualquier persona**,
  no solo a los productores intermediarios (Fernando, el mismo día). Los
  días 1–10 nunca cobran; desde el día 11 corre normal (`LoanBalance`
  cuenta desde `Loan#interest_starts_on`).
- **Pendientes del Resumen** (Fernando, 2026-11-22): a la izquierda, una
  tarjeta vertical (`loans/home/_pending`) con **vencidos**, **vencen
  pronto** (7 días), **insumos por entregar** y **con café para abonar**
  (solo si ve Cobrar con café), los primeros 5 de cada uno y «Ver los N»;
  a la derecha las cifras, más pequeñas (`.stat-compact`).
- **Resumen de Préstamos** (Fernando, 2026-11-12): además de lo que se
  debe, **capital cobrado** e **interés cobrado** de todos los abonos (lo
  que cada abono guardó en `principal_amount` / `interest_amount`, de
  cualquier forma de pago). **Cada cifra abre su detalle**: lo que se debe,
  la lista de préstamos «Por cobrar» (o los vencidos); lo cobrado, el
  reporte de abonos con «Todo» (solo si ve Reportería; si no, la cifra no
  es enlace). Capital e interés cobrados también en los totales de la
  lista de préstamos y en el cierre diario de préstamos.
- **Efectivo e insumos aparte** (Fernando, 2026-11-12) [CONFIRMADO]: el
  capital prestado, cobrado y por cobrar se separa en efectivo e insumos;
  **cada abono de capital se reparte en la proporción en que se prestó**
  (`Loan.split_principal`: el efectivo redondeado al centavo y los insumos
  el resto; `LoanBalance#cash_paid` / `supplies_paid` / `cash_owed` /
  `supplies_owed`); **el interés no se reparte**. Sale en el Resumen
  (grupos «Por cobrar hoy», «Prestado», «Cobrado», cada cifra abre la lista
  filtrada), en los totales de la lista y su impresión, el detalle de un
  préstamo mixto, el estado de cuenta, el cierre diario y «Por cosecha».
  Filtro `LoanFilter#composition` («Lleva»: `with_cash` = solo efectivo o
  mixto, `with_supplies` = solo insumos o mixto).
- **Lista de préstamos** (Fernando, 2026-11-12): filtra también por **la
  zona de la persona** (`LoanFilter#zone_id`: un id o `none`, «Sin zona») y
  por estado «Por cobrar» (`unpaid`: al día y vencidos, solo del filtro).
  **Con algún filtro**, arriba de la lista salen los **totales de todo lo
  filtrado** (`LoanTotals`, `loans/loans/_totals`: préstamos, personas,
  capital prestado, capital cobrado, interés cobrado, capital pendiente,
  interés a hoy y debe hoy),
  no solo de las filas cargadas. «Imprimir» (sigue los filtros) abre
  `loans/loans#print`: membrete, los filtros en palabras, los totales y la
  tabla de todos los filtrados (hasta `PRINT_LIMIT`, los totales cuentan
  todos), con la ventana de impresión sola (`?print=1`). En **Cartera por
  zona**, «Ver préstamos» abre la lista con esa zona y «Por cobrar».
- **Pantallas de cobro** (Fernando, 2026-11-03; en la barra del módulo).
  Solo leen y suman lo que el sistema ya guarda; ninguna cambia una regla:
  - **Cobrar con café** (`CoffeeCollectionFilter`, pide ver Préstamos **y**
    Compra de café, `Loans::CoffeeCollectionPolicy`): cada persona que debe
    y tiene compras cuyo dinero todavía puede ir a sus préstamos (no
    anuladas, factura sin pagar, con algo disponible: la misma cuenta de
    `Purchase#available_for_loans`, con lo precargado en
    `#available_for_loans_loaded`). Lo que debe hoy, cuándo vence, sus
    compras y «Abonar con café» en cada una: el pago con café de siempre en
    el modal, que decide cuánto (pide crear en `loans`, `#settle?`). Filtro
    por las compras de hoy, de 7 o de 30 días. Lista en vivo, ordena en
    el servidor.
  - **Calendario de cobro** (`LoanCalendar`): lo que deben hoy los
    préstamos por cobrar por la semana en que vencen (lunes a domingo):
    «Vencidos», esta semana desde hoy, las 12 siguientes y «Más adelante».
    Tocar una semana cambia solo su frame (`?week=`); su lista trae
    teléfono, «Registrar abono» y «Estado de cuenta». Sin semana, abre
    esta semana, o los vencidos si esta semana no tiene nada.
  - **Cartera** (`LoanAging`): lo que deben hoy por tramo (al día: vence en
    más de 30 días; vence en 30 días; vencido 1–30, 31–60, 61–90 y más de
    90) y por la zona de la persona. «Ver préstamos» abre la lista con
    `due_from`/`due_to` (filtros nuevos de `LoanFilter`, «Vence desde /
    hasta»).
  - **Por cosecha** (`LoanSeasons`): **un préstamo es de la cosecha de su
    fecha** (Fernando, 2026-11-03: «el 1 de septiembre inicia cada
    temporada nueva»; `Loan#season`, sale en el detalle). Por cosecha:
    prestado, cobrado (abonos de esos préstamos, en cualquier fecha) y de
    eso interés, capital recuperado (%), lo que deben hoy, pagados y
    vencidos. «Ver préstamos» filtra por `season_year` (nuevo en
    `LoanFilter`, «Cosecha»).
  - **Cierre diario** (`LoanDailyClose`, imprimible con membrete): lo
    prestado ese día (efectivo e insumos) y lo cobrado por forma de pago;
    por cuenta, lo que salió (efectivo prestado) y entró (abonos en dinero).
    Con café o por planilla cuentan como cobrado, no como dinero.
  - **Simulador** (`LoanSimulation`, nada se guarda): monto, tasa, fecha,
    días o fecha de pago y tipo intermediario → cuánto debería con
    `LoanBalance` (sin abonos), el interés por día y mes por mes. Calcula
    al cambiar un campo, dentro de su frame.
- **Lo que debe el productor, al comprar** (Fernando, 2026-11-03): la
  ficha de «Nueva compra» lo resalta («… al guardar la compra puedes
  abonar con este café»), el aviso al guardar dice cuánto debe y la
  sección de préstamos del detalle de la compra se resalta cuando su café
  puede pagar; en «Facturar compras», «Abonar con esta compra» junto a cada
  compra. Solo para quien puede hacer el pago con café.
- **Vencen pronto** (Fernando, 2026-11-03): el Inicio y Tareas pendientes
  («Vencen pronto») traen los préstamos que vencen de hoy a 7 días
  (`Dashboard::DUE_SOON_DAYS`), con «Registrar abono».
- **Recibo del pago con café** (Fernando, 2026-11-03, como pide la
  cláusula cuarta del contrato): el café entregado (compra, fecha, estado,
  libras netas, QQ, precio por libra, valor) y lo abonado a ese préstamo,
  además del saldo que ya traía. La calidad espera sus categorías.
- **Plazo en días** (Fernando, 2026-10-12): el formulario tiene «Plazo
  (días)» entre la fecha del préstamo y la fecha límite. Escribir los días
  llena la fecha límite y elegir la fecha muestra los días
  (`loan_term_controller.js`); se guardan solo las fechas y el detalle
  muestra el plazo (`Loan#term_days`).

- **Ficha de la persona en «Nuevo préstamo»** (Fernando, 2026-10-15): el
  formulario usa todo el ancho y a la derecha (abajo en angosto) lleva la
  tarjeta de la persona elegida (`loans/borrowers#show`, frame
  `borrower-card`, `record_card_controller.js` la recarga en cada
  `record-picker:picked`): contacto, roles y zona; lo que debe hoy, score,
  préstamos por cobrar y vencidos (`CreditAccount`); y, si es productor y
  el usuario ve Compra de café, el café de la temporada y lo pendiente
  (`ProducerProfile`). Pide ver Préstamos (`CreditAccountPolicy`).

- **Recibo de abono**: cada abono tiene su recibo imprimible (original y
  copia, **cada uno en su hoja**, Fernando 2026-10-13) con el saldo que quedó a la fecha del abono. Al
  registrar un abono se abre solo en el modal (`close_modal_with visit:`).
