# Fincas (`farms`) — fase 1

Reglas generales (permisos, formularios, listas, «todo debe cuadrar») en el CLAUDE.md raíz y en `app/policies`, `app/views`, `app/models`. Los modelos de este módulo están en `app/models/` (carpeta plana).

Reglas decididas por Fernando el 2026-10-10 [CONFIRMADO]:

- Varias fincas (`Farm`); cada una con muchas planillas (`Payroll`), cada una
  con nombre, fechas (fin opcional) y tipo:
  - **Por día** (`daily`): días de asistencia × salario por día. El salario
    sale del **rol** del empleado en esa planilla (`PayrollRole`) o de su
    **salario propio**, que manda sobre el del rol. La asistencia se marca
    por día: completo (1), medio (½) o ausente (sin registro).
  - **Por obra / tarea** (`task`): el valor de la tarea se divide en **partes
    iguales** entre quienes la hicieron (L 1,000 entre 4 = L 250 c/u); se
    paga en el período de la fecha en que se terminó. El valor es un
    **monto fijo o cantidad × precio** (`PayrollTask#pricing`, Fernando,
    2026-10-16): **por manzana** (las trabajadas, sin pasar de la
    extensión de la finca; si la finca no la tiene, el formulario la pide
    y se guarda en la finca junto con la tarea, todo o nada), **por
    barril** (fumigación, foliar: barriles × precio por barril; los
    litros del barril, 200 por defecto, solo se anotan) o **por abono
    aplicado** (quintales o libras × precio). `task_pricing_controller.js`
    muestra los campos de cada forma y calcula el valor; el servidor
    manda. Una obra puede durar
    un día o unas horas: planilla con la misma fecha de inicio y fin. Los centavos que sobran van uno a uno a los primeros
    por apellido (decisión de implementación).
  - **Corte de café** (`harvest`): latas por empleado por día × precio de la
    lata de la planilla. Las latas van **de cuarto en cuarto** (0.25, 0.50,
    0.75, 1.00, 1.25…; `HarvestEntry::CAN_STEP`, Fernando, 2026-10-12). Los **caporales** no cortan: tienen salario fijo
    por día (Fernando, 2026-10-10). En corte, quien tiene rol o salario
    propio gana por día con asistencia (`PayrollMember#paid_by_day?`), y
    los cortadores van sin rol y ganan por latas. La asistencia se marca
    igual que en la planilla por día (completo, medio, ausente), y las
    pantallas los muestran en grillas separadas. Un empleado con latas no
    pasa a ganar por día, ni al revés. Cada línea de pago guarda cómo se
    ganó (`PayrollPaymentLine#basis`).
- Empleados = personas con rol **Colaborador** (`PayrollMember`).
- **Una persona en varios roles** (Fernando, 2026-10-17: «trabajó como
  chofer por 3 días y luego como jornalero por 2 días»): **solo en
  planillas por día**, la misma persona puede estar varias veces, **una por
  rol** (índice único `payroll_id, person_id, payroll_role_id` con
  `NULLS NOT DISTINCT`: un salario propio sin rol cuenta como un rol más).
  En corte y por obra cada persona va una vez, y una planilla con alguien
  repetido no deja de ser por día. **Un día va en un solo rol**
  (`PayrollAttendance#day_free_in_other_roles`; la asistencia borra antes
  de marcar, así un día se pasa de un rol a otro en un solo guardado).
  «Otro rol» en Empleados abre el formulario con la persona elegida.
  Al pagar, **una tarjeta por persona** con lo de cada rol y sus préstamos
  descontados **una vez, sin pasar de su total**
  (`PayrollPaymentIssuer#person_lines`); la planilla de pago trae **una
  línea por rol** con su firma. Decisión de implementación: el descuento se
  reparte entre sus líneas en orden (ninguna queda bajo cero) y los abonos
  apuntan a su primera línea. La pestaña «Préstamos» la muestra una vez.
  Guía `help_guides.processes.payroll_several_roles`.
- **Períodos** (`PayPeriod`): semanal (cierra el sábado), quincenal (1–15 y
  16–fin de mes) o mensual (fin de mes). El primero empieza en la fecha de
  inicio y el último termina en la de fin. **Un período nunca termina el
  mismo día que empieza** (Fernando: "se paga el sábado lo trabajado durante
  la semana"): una planilla que empieza un sábado paga ese día con el
  sábado siguiente. Solo una planilla que termina ese mismo día (obra de un
  día) tiene un período de un día. Los períodos por venir se listan como
  "Próximo" hasta la fecha de fin (sin fecha de fin, solo el siguiente). El último día de un período es su día de
  pago: desde ese día está "por pagar" (`PayPeriod#due?`).
- **Editar una planilla**: la frecuencia y las fechas se pueden cambiar
  siempre; los períodos pagados se quedan como se pagaron y los que faltan
  se recalculan con la configuración nueva (un período sin pagar que choca
  con uno pagado termina el día antes). Las fechas no pueden dejar fuera
  días con trabajo o pagos registrados, y con pagos el tipo ya no cambia.
  Salarios, roles y precio de la lata cambian lo que se calcula para los
  períodos sin pagar; lo pagado queda guardado.
- **Pago de un período** (`PayrollPaymentIssuer`): guarda lo calculado
  (`PayrollCalculation`) por empleado, menos sus anticipos; al pagar se puede **abonar a
  préstamos** desde el salario, monto manual por préstamo, nunca más de lo
  que gana (abono normal con forma "Descuento de planilla"; requiere crear
  en `loans`). Un período pagado queda cerrado (asistencia, latas y tareas).
  Solo se quita el pago del último período, con sus abonos.
- **Anticipos** (plan maestro 2.1, Fernando 2026-12-04: «de la misma
  manera» que la Planilla interna; `PayrollAdvance`, `Farms::AdvancesController`):
  pestaña «Anticipos» de la planilla y «Dar anticipo» junto a cada
  trabajador (Empleados, asistencia y latas). Trabajador activo, fecha,
  monto, forma de pago, cuenta (obligatoria) y observación; abre su recibo
  (original y copia). Sale de la cuenta ese día (Movimientos,
  `AccountBalance`, Entradas y salidas). Al pagar el período que tiene su
  fecha se resta **completo, primero y una vez por persona** (varios roles:
  del total, repartido línea por línea como los préstamos):
  ganado − anticipos − préstamos = a pagar; el pago saca de la cuenta solo
  el resto, y el costo de la planilla sigue siendo lo ganado. Sin tope al
  darlo, como en la Planilla interna; si los anticipos pasan de lo ganado,
  o la persona no ganó nada en el período, **el período no se paga** hasta
  revisarlo. No se da con fecha de un período pagado, no se edita, se
  quita solo mientras no se descontó; quitar el pago lo libera. Lo da
  quien puede crear en Planillas.
- **Préstamos de los empleados** (Fernando, 2026-10-17): la planilla tiene
  la pestaña «Préstamos» (solo para quien ve Préstamos,
  `Loans::CreditAccountPolicy`): cada empleado con lo que debe hoy, sus
  préstamos por cobrar y vencidos, su score y «Estado de cuenta» en el
  modal (`PayrollLoanFilter`, filas calculadas con `CreditAccount`).
  «Abonar» junto a cada préstamo abre el abono normal (efectivo,
  transferencia o cheque; pide crear en `loans`) con `payroll_id`: al
  guardar vuelve a la pestaña con el recibo abierto. «Pagar período»
  enlaza el estado de cuenta de quien debe. Guía de proceso
  `help_guides.processes.payroll_loans`. No cambia ninguna regla del
  descuento de planilla.
- **Sin séptimo día, décimo, IHSS ni otras deducciones o bonos** por ahora
  (las horas y días extra sí, ver abajo).
- **Gastos** por planilla con fecha, categoría (catálogo `ExpenseCategory`,
  se desactiva, no se borra), descripción y monto. **Categorías en dos
  niveles** (Fernando, 2026-11-03), como las de Control financiero:
  «Agregar subcategoría» en una de primer nivel (Transporte › Combustible,
  `ExpenseCategory#parent`, `#full_name`); el nombre es único entre sus
  hermanas. El gasto lleva la de primer nivel o una subcategoría; filtrar
  (pestaña Gastos, reporte) por una de primer nivel trae también sus
  subcategorías (`ExpenseCategory.family_ids`), y el reporte agrupa por
  categoría (primer nivel) o subcategoría. Costo total de la
  planilla = pagado (bruto) + gastos.
- El Resumen del módulo muestra los períodos terminados sin pagar y una
  tarjeta por planilla activa o por iniciar (período de hoy, día de pago,
  lo que lleva, empleados y «Asistencia/Latas de hoy»), la que se paga
  primero arriba.
- **Parcelas y variedades** (Fernando, 2026-11-15) [CONFIRMADO: «lote es
  una parcela de la finca»; la variedad se registra por finca y por
  parcela; si el productor no da el nombre de la finca, se escribe el del
  lugar o la aldea]. Cada finca tiene **parcelas** (`FarmPlot`: nombre único
  en la finca, extensión opcional en su unidad, variedades, se desactiva
  si una compra la nombra), escritas en el mismo formulario de la finca
  (`farm_plots_form_controller.js`, `farms/farms/_plot_fields`). Finca y
  parcela llevan **una o varias variedades** del catálogo `CoffeeVariety`
  (Fincas → Variedades, `farms/coffee_varieties`, permiso de Fincas; se
  agregan, renombran y desactivan; la migración lo empezó con Lempira,
  IHCAFE 90, Parainema, Catuaí y Catimor), guardadas como `variety_ids`
  (se auditan como un campo). En «Nueva compra», después de la finca, la
  **parcela opcional** de esa finca (`farm_plots_controller.js`; el servidor
  la quita si no es de la finca). El detalle de la finca lista sus
  parcelas con extensión, variedades y compras. Al fusionar personas, las
  parcelas pasan con su finca (una del mismo nombre se junta). Las 29
  fincas «Lote 1»… de antes se convierten con la tarea
  `farms:plots_from_lots` de Mantenimiento de datos (nombre de la finca:
  su dirección, si no su municipio, si no la zona del productor;
  variedades leídas de las observaciones), pendiente de correr en
  producción.
- **Dueños del negocio** (Fernando, 2026-11-16) [CONFIRMADO]: casilla
  «Dueño del negocio» en la persona (`Person#business_owner`, solo la marca
  un administrador, en Administración → Personas; insignia en su detalle).
  Elegido como productor en «Nueva compra», la finca puede ser una suya o
  **cualquiera de las fincas del negocio** («Niebla Dorada · del negocio»;
  son de todos los dueños; `Producer#purchase_farms`, `Farm#purchase_label`,
  `Purchase#farm_belongs_to_producer`). Es una **compra normal** (precio,
  factura, abonos) y **suma a sus QQ de temporada**. La migración
  `AddBusinessOwnerToPeople` marcó como dueño al productor «Finca propia» y
  pasó su finca a las del negocio, con sus compras.
- **Fincas propias** (Fernando, 2026-10-18): las listas de fincas (Fincas
  y Administración) filtran por dueño: todas, las del negocio («Fincas
  propias») o las de productores (`FarmFilter#owner`). La búsqueda encuentra
  también **por el nombre del productor** dueño (Fernando, 2026-11-13), cada
  palabra sin acentos.
- **Extensión de la finca** (Fernando, 2026-10-14): opcional, en
  manzanas, hectáreas o metros cuadrados, la que el usuario prefiera; se
  guarda como se escribió (`area_value`, `area_unit`) y las otras se
  calculan (`FarmArea`): **1 manzana = 6,988.96 m²** [CONFIRMADO], 1 ha =
  10,000 m². El formulario tiene una casilla por unidad y al escribir en
  una se llenan las otras (`farm_area_controller.js`, `farms/farms/
  _area_fields`); la lista de fincas la muestra y ordena.
- **Cifras de la finca** (Fernando, 2026-10-14; `FarmProfile`,
  `farms/farms/_profile`): bajo las cuentas de planillas, «Café vendido de
  la finca» (QQ, valor, compras y precio promedio por libra de las compras
  que la nombran; solo para quien ve Compra de café), «Corte de café»
  (latas, pagado por latas, días de corte y cortadores, si tiene
  planillas de corte), «Rendimiento por extensión» (QQ por manzana y
  hectárea, valor y latas por manzana; sin extensión, pide escribirla) y
  «Lo generado contra lo gastado» (valor del café comprado − planillas
  pagadas − gastos, y costo por QQ). Son de todas las fechas; por período
  y para comparar fincas, el reporte **Rendimiento de fincas**
  (`FarmsReport`, pide Fincas y Compra de café).
- **Horas y días extra** (Fernando, 2026-10-14): cada planilla por día o de
  corte tiene, opcional, el **valor de la hora extra**
  (`Payroll#overtime_hour_rate`; no en planillas por obra). En la
  asistencia, al final de la fila de quien gana por día (también los
  caporales del corte), sus **horas extra y días extra del período**
  (`PayrollOvertime`, uno por empleado y período). Horas × valor de la hora
  de la planilla; días × su salario por día; se suman a «A pagar» y al pago
  del período, y la línea de pago guarda horas, valor, días y monto
  (`PayrollPaymentLine#overtime_*`). Sin valor de la hora no se anotan
  horas (la casilla queda cerrada con el aviso). Reglas
  **confirmadas** (Fernando, 2026-10-25): los días extra van de medio
  en medio (como la asistencia) y las horas aceptan cualquier decimal.
- **Grilla de asistencia y latas** con columnas de ancho fijo
  (`timesheet-grid`, `.timesheet-cell`): cada casilla queda centrada bajo
  su día y su total (Fernando, 2026-10-14: «aparecen desalineados»; un
  system spec mide la alineación).
- **Navegación del módulo** (Fernando, 2026-10-13: «hay muchas
  redirecciones y en varias partes no hay manera de regresar»): la finca es
  una **página** (centro de sus planillas), no un modal; se abre con
  «Abrir» o tocando su fila, y su lista de planillas no repite la columna
  «Finca» (`show_farm: false`). Finca, planilla, asistencia/latas, «Pagar
  período» y planilla de pago llevan arriba la ruta **Fincas › finca ›
  planilla › pantalla** (`shared/_breadcrumbs`, `FarmsBreadcrumbsHelper`;
  en el celular, solo «← padre»): una planilla siempre muestra su finca,
  venga de donde venga. Las pestañas de la planilla cambian dentro del
  frame `payroll-tab` sin recargar (la URL sigue). La acción principal de
  la planilla es «Asistencia/Latas de hoy»; en la asistencia, «Pagar este
  período» se resalta al llegar su día de pago y «Ver la planilla»
  regresa; «Pagar período» tiene «Revisar asistencia/latas» y su
  «Cancelar» vuelve a los períodos; la planilla de pago tiene «Volver a
  la planilla». Las cifras de finca y planilla llenan cada fila (sin
  huecos). `shared/_breadcrumbs` sirve para cualquier pantalla con padres.
- **Asistencia en pantalla** (Fernando pidió Fincas más moderna e
  intuitiva, 2026-10-12): cada día es un botón que se toca para pasar de —
  a 1 y a ½ (`day-toggle`, `timesheet_controller.js`; el campo oculto es lo
  que se envía). «Todos» llena un día y «Todo el período» a una persona.
  Se guarda con una barra fija abajo que avisa los cambios sin guardar y
  pregunta antes de salir (`unsaved_changes_controller.js`). El detalle de
  la planilla muestra arriba el período de hoy y filtra los períodos con
  etiquetas de estado (frame `periods-list`); las listas de planillas usan
  filtros en vivo (`farms/payrolls/_live_list`), igual que la pestaña
  Empleados. «Pagar período» deja fecha, totales y botón en una columna
  fija a la derecha. Las tareas eligen a sus participantes con tarjetas
  marcables, «Todos / Ninguno» y cuántas personas van.
