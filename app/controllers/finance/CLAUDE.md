# Control financiero (`finance`, Fernando, 2026-10-23)

Reglas generales (permisos, formularios, listas, «todo debe cuadrar») en el CLAUDE.md raíz y en `app/policies`, `app/views`, `app/models`. Los modelos de este módulo están en `app/models/` (carpeta plana).

Lo que ofrece el contrato: registro, clasificación y control de todas las
salidas de dinero (gastos, inversiones y similares). Reglas [CONFIRMADO]:

- **Cuentas** (`MoneyAccount`): caja o banco, con saldo inicial y su
  fecha; cada una dice para qué formas de pago se sugiere (`default_for`).
  **Ya no hay cuenta de préstamos** (Fernando, 2026-11-23: «los
  préstamos en efectivo salen de la caja principal … no quieren tener las
  cuentas en negativo»; antes, desde el 2026-11-01, «Préstamos» llevaba lo
  prestado y quedaba en negativo): la tarea de Mantenimiento
  `loans:to_cash_box` (`Maintenance::LoansToCashBox`) pasa los préstamos
  en efectivo desde la apertura de la caja y los abonos en dinero a la
  caja (la cuenta sugerida para efectivo); los préstamos de antes de su
  apertura quedan **cartera previa** (`Loan#outside_cash`: sin cuenta,
  fuera de Movimientos, Consolidación y saldos; darle una cuenta lo
  quita) y la cuenta de préstamos se desactiva. Préstamos y abonos nuevos
  sugieren la cuenta de su forma de pago (`MoneyAccount.for_loans` solo si
  alguien vuelve a marcar una). **Los abonos con café y por planilla no
  llevan cuenta**: no mueven dinero (`LoanPayment::IN_ACCOUNT` = las formas
  de pago en dinero). Las cifras de dinero de los préstamos están en el
  **Resumen de Préstamos** («Dinero de los préstamos»: efectivo que salió
  de las cuentas, abonos en dinero, con café, por planilla y el neto),
  cada cifra con su ⓘ que explica cómo se calcula (`info_tip`). Tras
  aplicar la tarea, la caja necesita un arqueo real («Cuadrar cuentas»).
  Saldo = inicial + entradas − salidas (`AccountBalance`, sumas en SQL de
  todas las fuentes). Se desactivan; no se borran. Estado de cuenta
  imprimible con el saldo después de cada movimiento. **La lista son
  tarjetas** tipo tarjeta de crédito (Fernando, 2026-10-25), con los
  colores de su banco: Ficohsa azul, Banco Atlántida rojo con blanco,
  BAC Honduras rojo, Banco de Occidente naranja con blanco; otro banco,
  uno de cuatro estilos (`OTHER_STYLES`, fijo por cuenta), y la caja,
  café. Toda la tarjeta abre el detalle, que la repite junto a sus datos.
  **Rediseñadas a partir de las tarjetas reales de cada banco** (Fernando,
  2026-10-24), sin sus logos ni marcas de Visa o Mastercard: el arte es
  un SVG por banco (`_card_art`), con chip, «sin contacto», número en
  relieve y el nombre del banco armado como en su tarjeta (`wordmark` en
  `honduras_banks.yml`). **Miden 26rem en la lista y en el detalle**; en
  angosto se achican enteras (todo adentro en `cqw`). **La caja va
  primero** (la más usada) y tiene su propio diseño, grabada como un
  billete: guilloché dorado que sale del medallión con el grano de café,
  marco dorado, el nombre del negocio como emisor y el saldo grande.
  El banco se elige de `db/data/honduras_banks.yml` (datos de referencia,
  como los departamentos) o «Otro banco» y se escribe (`bank_key`
  `other` + `bank_name`); una caja no lleva banco.
- **Cuenta en todos los pagos**: abonos a factura (también al facturar),
  pagos a carreros, préstamos (la parte en efectivo), abonos a préstamos
  (con café o por planilla no llevan), pagos de planilla, gastos de
  planilla y cobros de ventas llevan `money_account_id` (opcional,
  `HasMoneyAccount`); `money_account_controller.js` sugiere la de la forma
  de pago hasta que el usuario elige otra. Lo viejo queda «sin cuenta» y
  se muestra aparte. Los recibos dicen la cuenta.
- **Saldos de apertura** (Fernando, 2026-11-18: las cuentas estaban en
  negativo sin su saldo inicial): Cuentas → «Saldos de apertura»
  (`finance/opening_balances`, pide editar en Cuentas). Por cuenta activa,
  día por día de todas las fuentes de `AccountBalance`
  (`OpeningBalanceCheck`): saldo de apertura, primer movimiento, saldo más
  bajo y desde cuándo quedó en negativo, el **mínimo** de apertura para
  que nunca lo esté y si hay movimientos antes de la fecha de apertura; ahí
  mismo se escribe la fecha y lo que había de verdad.
- **Foto del comprobante con el celular** (Fernando, 2026-11-18): en
  gastos, gastos de salida y entradas de insumos, una foto se achica en el
  navegador a JPEG de 1600 px antes de enviarse
  (`receipt_input_controller.js`), así cabe en el límite de 1 MB. **«Tomar
  foto»** (Fernando, 2026-11-22: «en todo lugar donde se sube archivo»): el
  mismo controlador pone el botón, que abre la cámara (un campo con
  `capture`, sin nombre) y pasa la foto al campo; todo campo de
  comprobante usa `receipt_input_data` (`FormFieldsHelper`), también
  «Asignar gastos». La foto de perfil tiene el suyo (`shared/_photo_field`,
  cámara frontal).
- **Libro único** (`MoneyMovements`, «Movimientos»): todo lo que entra y
  sale de todos los módulos, **sin duplicar** (cada cosa se registra donde
  ocurre). Cada quien ve las fuentes de los módulos que puede ver. Las
  transferencias solo salen al elegir una cuenta. Cada movimiento lleva
  **fecha y hora** (su fecha a la hora en que se registró, `Movement#at`)
  y la lista va de lo más reciente a lo más viejo; los filtros siguen por
  día (Fernando, 2026-10-25).
- **Consolidación** (`finance/consolidation`, Fernando, 2026-10-25): los
  pagos y cobros de los otros módulos registrados sin cuenta, con filtros;
  se marcan (o «Marcar todos») y se les da una cuenta, o **la de su forma
  de pago** (los de planilla, sin forma de pago, esperan). **También la
  categoría** (Fernando, 2026-10-24: «que no se cambie para las entidades
  que no aplica»): solo en lo que la lleva (`AccountConsolidation::
  CATEGORIES`: los gastos de planilla, con las categorías de Fincas); al
  resto no se le toca y el aviso dice cuántos. Filtros: fechas, búsqueda,
  origen, forma de pago, entrada o salida y monto desde/hasta. Solo cambian
  cuenta y categoría, auditado como cambio del registro; pide editar en
  `finance`. «Entradas y salidas de
  dinero» (Reportería) lee de aquí, con filtro y agrupación por cuenta.
  **Cambiar la cuenta de lo que ya tiene** (Fernando, 2026-11-14): la
  casilla «Incluir los que ya tienen cuenta» (`ConsolidationFilter#with_account`)
  lista también esos, con su cuenta en una columna; marcarlos y asignar
  cambia la cuenta (y el saldo pasa de una a otra). Sin la casilla, solo
  salen los sin cuenta. «En la cuenta» (`ConsolidationFilter#in_account`,
  Fernando, 2026-11-20) lista solo los de una cuenta, p. ej. los abonos a
  préstamos que quedaron en la caja. `consolidation:revert` solo deshace cuentas que
  estaban vacías.
- **Gastos e inversiones** (`Expense`): categoría **propia, de dos
  niveles** (`FinanceCategory`; las de Fincas siguen aparte), detalle,
  beneficiario, fecha, monto, forma de pago, cuenta (obligatoria),
  número de comprobante y, **opcional, la foto o el PDF del comprobante**
  (`ExpenseReceipt`, en la base, JPG/PNG/WebP/PDF revisados por contenido,
  hasta 1 MB). Se editan y borran con permisos, auditados.
- **Gasto ↔ inversión** (Fernando, 2026-11-12) [CONFIRMADO]: al editar,
  se elige el tipo y la categoría del tipo nuevo (cada tipo tiene las
  suyas; `expense_kind_controller.js` muestra la lista del elegido). Pide
  poder crear en la otra pestaña (`ExpensePolicy` por tipo). Un gasto
  asignado a una salida no pasa a inversión (`Expense#investment_off_shipments`).
- **Otro ingreso** (`OtherIncome`: aporte del dueño, préstamo del banco…)
  y **transferencias** (`AccountTransfer`) se registran o se quitan.
- **Arqueo de caja** (`CashCount`, Fernando, 2026-10-25): lo que se contó
  en una cuenta (la caja, por lo general) contra el saldo del sistema al
  final de ese día (`AccountBalance`), guardado como estaba
  (`system_balance`), con quién contó y observaciones. Desde la cuenta
  («Arqueo», `finance/cash_counts`, pide crear en `finance`; se quita con
  borrar, no se edita; auditado). La cuenta lista sus arqueos con la
  diferencia (en rojo si falta). **Desde el 2026-11-20 la diferencia
  entra al saldo** (Fernando: «dejar cuadrada la caja desde hoy en
  adelante», todas las cuentas): `CashCount#adjustment` = contado −
  sistema, en `AccountBalance` y en Movimientos como «Ajuste por arqueo»;
  tras el arqueo la cuenta dice lo contado y el siguiente parte de ahí.
  Los de antes quedaron en 0. Solo se quita el último de cada cuenta.
- **Presupuesto oculto** (cliente, 2026-12-18: «ocultar»): sin enlace en
  el menú ni tarjeta en el Inicio de Control financiero, y «Sobre el
  presupuesto» ya no sale en Tareas pendientes. La pantalla y su permiso
  siguen (por URL), para volver a mostrarlo.
- **Presupuesto** (`Budget`, `BudgetSheet`): por categoría de primer nivel
  y mes de la temporada, contra los gastos e inversiones de esa categoría
  y sus subcategorías. Resaltado al pasarse; en el Inicio y en Tareas
  pendientes.
- Resumen: saldos, el mes contra los mismos días del anterior, por dónde
  y en qué categoría salió, el presupuesto del mes y los últimos
  movimientos. Reportería: `ExpensesReport` (con KPI de presupuesto).
- **Ingresos** (`finance/incomes`, Fernando, 2026-10-24): todo lo que
  entró (cobros de ventas, abonos a préstamos en dinero y otros ingresos,
  de `MoneyMovements`, `IncomeFilter`), con el total y lo de cada origen;
  «Registrar ingreso» anota un `OtherIncome`. Las transferencias no son
  ingresos.
- **Préstamos de los dueños** (`OwnerLoan`, `finance/owner_loans`,
  submódulo `finance.owner_loans`, Fernando 2026-11-15) [CONFIRMADO: deudas
  de los dueños con un banco o un tercero; interés opcional por préstamo].
  Es un **desarrollo cotizado aparte** (apagado hasta que el usuario 1 lo
  active en el Centro de control). Dueño que lo debe y prestamista (texto),
  fecha, monto, tasa mensual (0 = sin interés), fecha límite opcional.
  Interés y abonos como en Préstamos: `LoanBalance` (interés simple por día
  sobre el capital pendiente; cada abono paga primero el interés y guarda su
  reparto), no pasa de lo que se debe, en orden de fecha, solo se quita el
  último; se edita mientras no tenga abonos. Decisión de implementación,
  **pendiente de confirmar**: con cuenta, el préstamo **entra** a esa cuenta
  y cada abono **sale** de la suya (`MoneyMovements` `owner_loans`,
  `owner_loan_payments`, `AccountBalance`); sin cuenta no mueve saldos.
- **Planilla interna** (`finance/staff`, Fernando, 2026-10-24: «planilla
  interna del negocio») [CONFIRMADO]:
  - **Roles** (`StaffRole`): **salario mensual**; frecuencia semanal,
    quincenal o mensual (los períodos de `PayPeriod`, como Fincas); y **valor de la
    hora extra por rol** (sin él no se anotan horas). Los del Excel del
    cliente (CEO, Administración, Chofer, Cargador, Bodeguero, Trabajadora
    DMC, Cargador de bodega) los crea la migración `AddExcelStaffRoles`
    **sin salario**: un rol puede esperar sin salario ni frecuencia (las dos
    o ninguna, `StaffRole#priced?`) y nadie de ese rol tiene períodos por
    pagar hasta llenarlos (Fernando, 2026-10-24).
  - **Se paga como el Excel del cliente** (Fernando, 2026-10-25; cambia el
    «monto fijo por período» del 2026-10-24) [CONFIRMADO]: cada período paga
    **salario mensual ÷ 30 × días trabajados** (`StaffMember#period_days`,
    `#earned`), marcados día por día, completo o medio (`StaffAttendance`).
    **Mes de 30 días**: un período trabajado completo cuenta 15 días en
    quincena (30 mensual, 7 semanal) aunque tenga 16 o 13; si faltó,
    cuentan los días marcados, sin pasar de esos. El pago guarda el salario
    mensual y los días (`monthly_salary`, `days_worked`); `salary` es lo
    devengado. Los días de un período pagado no cambian.
  - **Hoja de planilla** (`finance/staff_sheet`, `StaffSheet`), el Excel
    vivo, con tres vistas: **Quincena** (1–15 o 16–fin: se marca la
    asistencia, `staff_sheet_controller.js` recalcula días, devengado y
    total = devengado − anticipos; «Pagar a los marcados» paga juntos los
    períodos ya vencidos de esa quincena, con la misma fecha, forma de pago
    y cuenta; quien tiene metas por revisar u horas extra se paga desde su
    estado), **Mes** (los días de cada quincena, devengado, anticipos,
    total, pagado y lo que falta) y **Acumulado** (lo pagado mes por mes en
    la temporada —lo entregado más los anticipos descontados— y, del mes
    actual, lo pagado y lo que falta, estimado como si trabajara los días
    que quedan). Imprimible con membrete y columna de firma. En el Excel
    del cliente, Nahum (13,000, 4 días, anticipo L 100) dice L 1,733.33: no
    le restaron el anticipo; aquí siempre se resta.
  - **Empleados** (`StaffMember`): una persona con rol Colaborador, una
    vez, en un rol, desde una fecha (fin opcional); se desactivan. Puede
    **Al desactivarlo sin fecha de fin** (Fernando, 2026-11-16), su fin
    queda en el último día que trabajó o se le pagó: la hoja de planilla
    (Quincena y Mes) solo lo muestra mientras estuvo empleado y el Acumulado
    lo conserva (migración `EndInactiveStaffMembers` para los de antes). Puede
    tener **salario propio** (`salary_override`, Fernando, 2026-10-24: dos
    choferes del mismo rol con pago distinto), que manda sobre el del rol;
    la frecuencia y la hora extra siguen siendo las del rol. Sus
    períodos siguen la frecuencia del rol; los pagados se quedan.
  - **Anticipos** (`StaffAdvance`): salen de la cuenta el día que se dan y
    se restan **completos del pago del período** que tiene esa fecha.
  - **Metas** (`StaffGoal`): texto y bono en lempiras por período; al
    pagar se marca si la cumplió (el bono se suma). Además, un **bono
    libre** con su motivo al pagar.
  - **Pago** (`StaffPayment`, `StaffPaymentIssuer`, todo o nada): salario
    + horas × valor de la hora + bonos − anticipos; guarda cada parte y su
    recibo (original y copia). Sale de la cuenta el neto
    (`MoneyMovements`: `staff_payments`, `staff_advances`; `AccountBalance`).
    El Resumen avisa los períodos que llegaron a su día de pago.
  - Reglas **confirmadas** (Fernando, 2026-10-25): los
    períodos se pagan en orden y solo se quita el último (libera sus
    anticipos y metas); si los anticipos pasan de lo ganado no se paga; un
    anticipo o una meta no van en un período ya pagado; la cuenta es
    obligatoria; las vistas Mes y Acumulado cuentan por quincenas aunque
    un empleado se pague semanal o mensual.
- **Utilidad** (`finance/profit`, `ProfitSheet`; cliente 2026-12-18 y Fernando 2026-12-24) [CONFIRMADO:
  «todo es el mismo dinero», por semana, mes y temporada, el café sin vender
  cuenta, un interruptor por cada cosa que suma y que resta]. **Solo
  administradores** (`Finance::ProfitPolicy`; suma todo el negocio, así que
  no es un submódulo de permisos). Cambiar un interruptor o una
  fecha pide las cifras al momento como turbo stream, sin botón
  (`profit_controller.js`); los apagados van en `?off=` (la actualización en
  vivo vuelve con los mismos) y se recuerdan en ese navegador; escucha
  `trading`, `sales`, `loans` y `finance` (también avisan los pagos,
  anticipos y gastos de planillas de fincas). Cada línea enlaza a la lista
  de donde sale. Decisiones de implementación, **pendientes de confirmar**:
  - El café comprado va por fecha de compra, pagado o no; lo demás, por el
    dinero que se movió (`MoneyMovements`).
  - **«Café» es el café en bodega y las ventas pendientes de cobro**
    (Fernando, 2026-12-24) [CONFIRMADO]; «Ventas cobradas» es solo lo
    cobrado, así una venta no cuenta dos veces. Los dos por lo que
    cambiaron: valor al terminar − valor al empezar; el café, a su costo
    (`CoffeeLots`): en bodega, en proceso y el que salió y no se ha vendido
    (de una salida en partes, lo que falta).
  - Abonos con café o por planilla cuentan como cobrados (la compra y el
    pago cuentan enteros); capital e intereses van aparte.
  - El dinero prestado **a los dueños** suma y su devolución y sus
    intereses restan, encendidos desde el inicio (Fernando, 2026-12-24)
    [CONFIRMADO]. El atajo «Sin préstamos» apaga el capital de los dos tipos
    de préstamo, no los intereses. Fuera: anticipos de compradores, transferencias y
    ajustes por arqueo.
  - Semana de lunes a domingo.
