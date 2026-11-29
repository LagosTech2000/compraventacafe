# compraventacafe

Software a medida de compra y venta de café para "Compra de Café el Rey David".
Herramienta interna, unos 10 usuarios, UI 100% en español.

## Reglas de trabajo (no negociables)

1. **No se inventan reglas de negocio.** Lo que falte se deja como punto abierto
   y se pregunta. Ver "Puntos abiertos" abajo.
2. **Nada que dependa de un punto abierto se construye.** Se pregunta o se
   detiene el trabajo.
3. **El código se escribe en inglés; la interfaz, solo en español** vía i18n.
   Ningún nombre de clase, tabla, columna o ruta lleva español.
4. **Sin secretos en el repositorio.** En desarrollo, PostgreSQL conecta por
   socket Unix con autenticación peer. En producción, variables de entorno.
5. **Cada commit se notifica a Fernando**: mostrar el mensaje completo del
   commit (título y cuerpo, con su hash) y una descripción corta de lo que
   cambia. Los mensajes de commit **no llevan** la línea `Co-Authored-By`.
6. **El desarrollo ocurre dentro de WSL (Ubuntu)**, en `~/code/compraventacafe`,
   nunca en `/mnt/c` ni en OneDrive. Sin Docker.

## Fuentes de verdad

| Documento | Qué define | Dónde |
| --- | --- | --- |
| Contexto técnico — Sistema de café | Decisiones técnicas, versiones y puntos abiertos | `claude.ai/code/artifact/6e691138-7661-4021-b95d-90f906d32172` |
| `docs/2026-09-27/CONTEXTO_CAFE_REY_DAVID.md` | Negocio: cuestionario del cliente + su Excel `COSECHA_2026L.xlsm`. Cada dato etiquetado `[VERIFICADO]`, `[CALCULADO]` o `[DESCONOCIDO]` | Solo local. **No se construye sobre un `[DESCONOCIDO]`.** |
| `docs/2026-09-26/PREGUNTAS_CLIENTE.md` | Primer cuestionario (ya respondido; sus respuestas están en el contexto) | Solo local |
| `docs/2026-09-28/PREGUNTAS_PRESTAMOS.md` | Preguntas de préstamos y pago con café (pendientes de respuesta) | Solo local |
| `docs/2026-09-28/PREGUNTAS_COMPRAVENTA.md` | Preguntas pendientes de compra y venta: quintal oro, cálculo por estado, calidad, precio, retención, salidas, contratos (pendientes de respuesta) | Solo local |
| `docs/2026-09-26/AMBIENTE.md` | Cómo montar y operar el ambiente | Solo local |

`docs/` se organiza en carpetas `AAAA-MM-DD` por **fecha de creación** del
archivo: la carpeta más reciente tiene lo más nuevo. Un documento nuevo va en
la carpeta del día en que se crea; al editarlo después, no se mueve.
**`docs/` es solo local**: está en `.gitignore` y nunca se sube a GitHub (el
repositorio es público y ahí va información del negocio del cliente).

El doc técnico etiqueta cada afirmación: `[CONFIRMADO]` (decidido por el dueño),
`[VERIFICADO: fuente]`, `[RECOMENDADO]`, `[RESUELTO]`, `[ABIERTO]`.

## Stack

| Pieza | Decisión |
| --- | --- |
| Framework | Rails 8.1.x |
| Ruby | 3.4.x — ver `.ruby-version` (Render lo lee) |
| Base de datos | PostgreSQL 18, igual en local y en Render |
| Frontend | Hotwire + vistas ERB |
| CSS | Tailwind (`tailwindcss-rails`, binario standalone, sin Node) |
| Autorización | Pundit |
| Autenticación | Generador nativo de Rails 8. **No Devise.** |
| Tests | RSpec (`rspec-rails`), `factory_bot_rails`, `pundit-matchers`; system specs con Capybara + Cuprite (Chrome sin ventana); `bullet` (consultas por fila) |
| Tareas en segundo plano | Sin Solid Queue/Cache/Cable. Las actualizaciones en vivo usan Action Cable con el adaptador `async` (en el mismo proceso: una instancia, un proceso de Puma) |
| Gráficos | Chart.js 4.4.7, build UMD oficial en `vendor/javascript/chart.umd.min.js` (importmap, sin Node) |
| Hosting | Render, plan de pago |
| Repositorio | `github.com/LagosTech2000/compraventacafe` |

## Glosario español ↔ inglés

El único lugar donde vive el español es `config/locales/es.yml`.

| Doc / UI (español) | Código (inglés) |
| --- | --- |
| Usuario del sistema | `User` |
| Persona | `Person` |
| Cliente | `Client` |
| Colaborador | `Collaborator` |
| Permiso / submódulo (pestaña del módulo) | `Permission` / `submodule_key` (`AppModule::SUBMODULES`, `"trading.invoices"`) |
| Módulo | `AppModule` (`Module` es palabra reservada de Ruby) |
| Ver / crear / editar / borrar | `read` / `create` / `update` / `destroy` |
| Administración | `administration` |
| Compra de café | `trading` |
| Fincas | `farms` |
| Préstamos | `loans` |
| Reportería | `reports` |
| Productor / intermediario / finca propia | `Producer` (`kind`: `producer` / `intermediary` / `own_farm`) |
| Carrero (rol de persona: trae el café con los carros del negocio y gana comisión) / pago a carrero | `Hauler` / `HaulerPayment` (`trading/hauler_payments#show` = recibo) |
| Precio por libra neta del carrero / comisión del carrero | `Hauler#price_per_pound`; en la compra `hauler_price_per_pound`, `hauler_commission` |
| Café corriente (solo pergamino húmedo) | `Purchase#common_coffee` |
| Tipo de daño (amarillo, broca, verde, pulpa, pelado) | `Purchase#damage_types` (`Purchase::DAMAGE_TYPES`: `yellow` / `borer` / `green` / `pulp` / `peeled`) |
| Préstamo tipo intermediario (10 días sin interés, para cualquiera) | `Loan#interest_grace` (`Loan::GRACE_DAYS`, `Loan#interest_starts_on`) |
| Tarea por monto fijo / por manzana / por barril / por abono | `PayrollTask#pricing`: `fixed` / `per_manzana` / `per_barrel` / `per_fertilizer` (`quantity`, `unit_price`, `barrel_liters`, `quantity_unit`) |
| Clave del IHCAFE (Instituto Hondureño del Café) | `Producer#ihcafe_code` |
| Ficha / resumen del productor | `ProducerProfile` |
| Zona | `Zone` |
| Compra (pesada) | `Purchase` |
| Uva / pergamino húmedo / pergamino seco | `cherry` / `wet_parchment` / `dry_parchment` |
| Humedad / daño / rendimiento | `humidity_percent` / `damage_percent` / `yield_factor` |
| Quintales (QQ) | `quintals` |
| Temporada | `Season` (`season_year` en la compra) |
| Compra anulada | `voided` (`voided_at`, `voided_by`) |
| Factura (recibo al productor) | `Invoice` |
| Cancelada / pago parcial / pendiente de pago (PXP) | `paid` / `partial` / `pending` (`Invoice::PAYMENT_STATUSES`; filtro `unpaid` = pendiente o parcial) |
| Abono a factura (pago al productor) / recibo de pago | `InvoicePayment` / `trading/invoice_payments#show` |
| Cierre diario | `DailyClose` |
| Cierre del día (todo el negocio, con candado) / día cerrado | `BusinessDayClose` (`administration/day_closes`) / `DayLock` (`locks_day`) |
| Préstamo / abono | `Loan` / `LoanPayment` |
| Insumo / insumo del préstamo / entrada de insumos (con sus líneas) / inventario de insumos | `Supply` / `LoanSupply` / `SupplyEntry` + `SupplyEntryLine` / `SupplyStock` |
| Insumo entregado / por entregar (del préstamo) | `LoanSupply#delivered_on`, `delivered_by` (`sales/supply_deliveries`) |
| Salida de insumos (venta por aparte / uso del negocio) y sus líneas | `SupplyExit` (`kind`: `sale` / `business_use`, `sales/supply_exits`) + `SupplyExitLine`; en el libro, `supply_sales` |
| Insumo de la empresa (combustible, aceite: no se presta) / despacho a un vehículo / pantalla «Combustible» | `Supply#business_use` / `SupplyExit` «Uso del negocio» con `vehicle_id` (y `purchase_id` opcional; `SupplyExit.dispatches`) / `sales/fuel_dispatches#show` (`FuelDispatchFilter`) |
| Vehículo que fue por el café | `Purchase#vehicle` |
| En bodega / disponible (insumos) | `SupplyStock::Row#in_warehouse` (entró − entregado − salió) / `#available` (entró − prestado − salió, puede ser negativo) |
| Lo propio (cada usuario ve lo que registró) | `OwnedRecord` (`owned`, `visible_to`, `OwnedRecord.visible?`), `Current.owner` |
| Lote de café comprado / factura del lote (parte en %) / proceso del lote | `CoffeeBatch` (`sales/coffee_batches`) / `CoffeeBatchInvoice` (`percent`) / `CoffeeBatchConversion` |
| Merma de la salida (compras de sus lotes − báscula local) | `Shipment#shrink_gross` / `#shrink_net`, `ShrinkSummary`, `ShipmentFilter#shrink` |
| Productores que no venden | `IdleProducers` (`trading/idle_producers`, tarjeta del Inicio) |
| Datos del motorista en la salida | `sales/driver_cards#show` (`driver_card_controller.js`) |
| Préstamo en efectivo / en insumos / mixto | `Loan#kind`: `cash` / `supplies` / `mixed` |
| Pago con café (abonar préstamos con una compra) | `PurchaseLoanSettlement`; abono con `payment_method: "coffee"` |
| Estado de cuenta / historial crediticio | `CreditAccount` |
| Score de pago | `PayerScore` |
| Recibo de abono | `loans/payments#show` (`LoanPayment#display_number`) |
| Finca (del negocio o de un productor) | `Farm` (`producer_id` vacío = del negocio) |
| Parcela de la finca (lo que el cliente llama «Lote 1») / variedad del café | `FarmPlot` (`Farm#plots`, `Purchase#farm_plot`) / `CoffeeVariety` (`variety_ids` en finca y parcela, `HasVarieties`) |
| Extensión territorial (manzanas / hectáreas / m²) | `Farm#area_value` + `area_unit` (`manzana` / `hectare` / `square_meter`), `FarmArea` |
| Cifras de la finca (café vendido, corte, rendimiento) | `FarmProfile`; reporte `FarmsReport` («Rendimiento de fincas») |
| Horas extra / días extra / valor de la hora extra | `PayrollOvertime` (`hours`, `extra_days`, por período) / `Payroll#overtime_hour_rate` |
| Fusionar personas | `PersonMerge` (`administration/person_merges`), acción de auditoría `merge` |
| Planilla (por día / por obra o tarea / corte por lata) | `Payroll` (`kind`: `daily` / `task` / `harvest`) |
| Rol de planilla / salario por día / salario propio | `PayrollRole` / `daily_wage` / `PayrollMember#daily_wage_override` |
| Empleado de planilla | `PayrollMember` (una `Person` con rol `Collaborator`) |
| Asistencia (día completo / medio día) | `PayrollAttendance` (`day_fraction` 1 / 0.5) |
| Latas cortadas / precio de la lata | `HarvestEntry` (`cans`) / `Payroll#can_price` |
| Caporal (en corte: no corta, salario por día) | `PayrollMember#paid_by_day?` (tiene rol o salario propio) |
| Tarea (obra) / participante | `PayrollTask` / `PayrollTaskParticipant` |
| Semanal / quincenal / mensual | `pay_frequency`: `weekly` / `biweekly` / `monthly` (`PayPeriod`) |
| Pago de planilla / planilla de pago | `PayrollPayment` + `PayrollPaymentLine` (`PayrollPaymentIssuer`) |
| Descuento de planilla (abono a préstamo) | `LoanPayment` con `payment_method: "payroll"` |
| Gasto de planilla / categoría de gasto (dos niveles) | `PayrollExpense` / `ExpenseCategory` (`parent`) |
| Reporte / reporte sugerido / filtro guardado ("Mis filtros") | `Report` (`app/reports/`) / `ReportPreset` / `SavedReport` |
| Período del reporte (hoy, este mes, temporada…) | `ReportPeriod` |
| Cifras del reporte / agrupar por | `Report.kpi` / `Report.group` |
| Plazo del préstamo (días) | `Loan#term_days` (no se guarda: sale de las fechas) |
| Datos que le faltan al productor / a la persona / a la finca | `Producer#missing_fields` / `Person#missing_fields` / `Farm#missing_fields` |
| Buscador al escribir (productor, persona, colaborador) | `PickerSearch` (`picker_searches#show`, `record_picker_controller.js`) |
| Ficha del productor en «Nueva compra» | `trading/producer_cards#show` |
| Etapas del préstamo (entregado, con abonos, pagado) | `LoanLifecycle` (`LifecycleSteps`, `shared/_lifecycle`) |
| Cobrar con café (quién debe y tiene café para abonar) | `CoffeeCollectionFilter` (`loans/coffee_collections#show`), `Purchase#available_for_loans_loaded` |
| Calendario de cobro / cartera por tramo y zona | `LoanCalendar` (`loans/collection_calendars#show`) / `LoanAging` (`loans/portfolios#show`) |
| Préstamos por cosecha / cosecha del préstamo | `LoanSeasons` (`loans/seasons#index`) / `Loan#season` (la de su fecha) |
| Cierre diario de préstamos / simulador de préstamo | `LoanDailyClose` (`loans/daily_closes#show`) / `LoanSimulation` (`loans/simulations#show`) |
| Préstamos que vencen pronto | `Dashboard#due_soon_loans` (`Dashboard::DUE_SOON_DAYS`) |
| Versión de los datos (caché de reportes) | `DataVersion` |
| Mantenimiento de datos (revisiones y tareas que completan datos) / corrida | `Maintenance` (`Maintenance::Task`, `Maintenance::Runner`) / `MaintenanceRun` |
| Centro de control / desarrollo cotizado aparte / valor por hora | `administration/control_center` / `PaidFeature` (`CATALOG`) / `ControlSetting#hourly_rate` |
| Préstamo de los dueños (lo que deben a un banco o tercero) / abono | `OwnerLoan` / `OwnerLoanPayment` (`finance/owner_loans`) |
| Límite de solicitudes (auditoría) | acción `rate_limited` (`RateLimitAudit`) |
| Mi configuración (datos, foto, contraseña, ventana o panel lateral, menú arriba o a la izquierda, huellas) | `UserSettingsController`; `User#window_style` (`modal` / `drawer`), `User#nav_position` (`top` / `left`) |
| Usuarios conectados / páginas recientes de un usuario | `Presence` + `PresenceChannel` / `PageVisit` |
| Café en la bolsa | `CoffeeMarket` (`coffee_markets#show`) |
| Foto de perfil (persona o usuario) | `ProfilePhoto` (`HasPhoto`) |
| Ubicación en el mapa | `latitude` / `longitude` (`HasAddress#located?`) |
| Huella digital (passkey) / entrar con huella | `WebauthnCredential` / `PasskeySessionsController` |
| Huella de una persona (lector ZK9500) / lector de huella (una PC) / programa del lector | `Fingerprint` / `FingerprintStation` / `tools/fingerprint_bridge` (FingerprintBridge) |
| Panel de la persona (al poner el dedo) | `PersonPanel` (`person_panels#show`, `fingerprint.js`) |
| Documentos privados (pagaré / contrato privado de préstamo) | `PrivateDocument` (`key`: `promissory_note` / `loan_contract`) |
| Variable de un documento / impresión de un documento | `PrivateDocumentVariables` (`<span data-variable="person.full_name">`) / `PrivateDocumentPrint` |
| Estado civil / nacionalidad | `Person#civil_status` / `Person#nationality` |
| Número en letras | `NumberWords` (palabras en `es.yml`, `number_words`) |
| Comercialización | `sales` |
| Comprador o cliente comercial (exportador / beneficio / intermediario; pestaña «Clientes comerciales», Fernando 2026-11-12) | `Buyer` (`kind`: `exporter` / `processor` / `other`) |
| Nueva salida (venta / procesamiento / traslado) | `sales/departures#new` (elige el tipo y abre su formulario) |
| Salida de vehículo (antes «de camión») / báscula local / báscula del comprador | `Shipment` / `origin_*` / `destination_*` (`ArrivalsController`, `shipments/:id/arrival`) |
| Nota de peso / remisión (número: el de la salida) / remisión impresa | `Shipment#weight_note_number` / `Shipment#number` / `sales/remissions#show` |
| Transportista / vehículo / motorista de la salida | `Carrier` / `Vehicle` (`own`: del negocio; antes `Truck`) / `Shipment#driver` (un `StaffMember`) o `driver_name` |
| Tipo de vehículo (camión, pick-up…) | `VehicleType` (`sales/vehicle_types`, `Vehicle#vehicle_type`) |
| Costo de la salida / lotes de la salida / gasto de la salida / gasto asignado | `ShipmentCostSummary` / `Shipment#coffee_batches` (`sales/shipment_batches`) / `ShipmentCost` / `Expense#shipment_id` |
| Pesadas de la salida (báscula local) | `ShipmentWeighing` (`Shipment#origin_weight_mode`: `single` / `weighings`) |
| En camino / pesada sin vender / vendida | `Shipment#status`: `in_transit` / `received` / `sold` (+ `voided`) |
| Venta / salida vendida / cobro de venta | `Sale` / `SaleLine` / `SalePayment` (`SaleIssuer`) |
| Anticipo (de comprador o banco) / aplicado a una venta (% del anticipo) / devolución en dinero / pendiente o cancelado | `BuyerAdvance` (`status`: `pending` / `cancelled`, `Buyer#advance_balance`) / `BuyerAdvanceSale` (`sales/buyer_advance_sales`, crea el `SalePayment` «con anticipo») / `BuyerAdvanceRefund` |
| Precio por libra / por quintal / libras por quintal (120 por defecto) | `Sale#price_unit`: `pound` / `quintal`; `Sale#quintal_pounds` (`Sale::QUINTAL_POUNDS`) |
| Tolerancia de diferencia de peso / de merma / motivo de cada una | `SiteSetting#weight_tolerance_percent` / `#shrink_tolerance_percent` (`WeightTolerance.percent` / `.shrink_percent`) / `Shipment#difference_reason` / `#shrink_reason` (`sales/shipment_reasons`) |
| Inventario / kárdex | `CoffeeStock` / `StockLedger` (`sales/stock#show`), reporte `CoffeeStockReport` |
| Conteo de bodega / ajuste por conteo / cuadre del día / no sacar más de lo que hay | `StockCount` (`sales/stock_counts`; `gross_weight`/`net_weight` = el ajuste) / kind `adjustment` del kárdex / `StockReconciliation` (`sales/stock_reconciliation#show`) / `StockGuard` |
| Bodega (por defecto) / traslado entre bodegas | `Warehouse` (`main`) / `WarehouseTransfer` (`sales/warehouse_transfers`) |
| Lote (lo que queda de una compra o de un proceso) / detalle de un inventario | `CoffeeLots` (`Lot`, `Portion`) / `sales/stock_states#show` (`/sales/stock/:coffee_state`, `total` = todo) |
| Valor del inventario (valor de compra + costos acumulados) | `CoffeeLots::Totals#value`, `#cost_per_pound` |
| Uva sin procesar (aviso / urgente) | `CherryAlert` (`SiteSetting#cherry_warning_hours` / `#cherry_critical_hours`) |
| QQ de compra (÷ 125) / QQ de venta (÷ libras por quintal de la venta) | `PurchaseCalculation.quintals` / `Sale#quintals` |
| Liquidación del comprador / lo que se cobra | `Sale#buyer_total`, `buyer_total_reason` (`sales/sale_settlements`) / `Sale#amount_due` |
| Diferencia de peso en lempiras | `Sale#difference_amount`, `SaleSummary#difference_amount` |
| Arqueo de caja | `CashCount` (`finance/cash_counts`) |
| Lo que debes y lo que te deben (Inicio) | `Dashboard#owed_by_business` / `#owed_to_business` |
| Proceso de café («Procesar café»: uva → húmedo, húmedo → seco; antes «conversión») / en proceso / resultado | `CoffeeConversion` (`sales/coffee_conversions`, `ConversionResultsController`) / `in_process` / `output_*` |
| Lugar de procesamiento / rendimiento estimado / merma | `ProcessingSite` (`sales/processing_sites`) / `CoffeeConversion#estimated_yield_percent` / `#shrink_weight` |
| Gasto de procesamiento (monto total / por libra / por quintal) | `ProcessingCost` (`pricing`: `total` / `per_pound` / `per_quintal`; `weight_side`, `weight_kind`, `quintal_pounds`) |
| Cierre de comercialización | `SalesDailyClose` |
| Control financiero | `finance` |
| Cuenta (caja / banco) / saldo de la cuenta | `MoneyAccount` (`kind`: `cash` / `bank`, `default_for`) / `AccountBalance` |
| Cuenta de préstamos («Se sugiere para: Préstamos») | `MoneyAccount::LOANS` (`MoneyAccount.for_loans`, `#for_loans?`) |
| Banco de la cuenta / tarjeta de la cuenta | `MoneyAccount#bank_key` (`HondurasBank`, `db/data/honduras_banks.yml`, `other`) / `finance/money_accounts/_card` (arte en `_card_art`, SVG; `BankCardHelper`), `.bank-card-*` |
| Gasto / inversión / comprobante | `Expense` (`kind`: `expense` / `investment`) / `ExpenseReceipt` |
| Categoría financiera (dos niveles) | `FinanceCategory` (`parent`) |
| Otro ingreso / transferencia entre cuentas | `OtherIncome` / `AccountTransfer` |
| Presupuesto mensual | `Budget` / `BudgetSheet` |
| Movimientos de dinero (libro único) | `MoneyMovements` (`MovementFilter`, `finance/movements`) |
| Consolidación (dar cuenta a lo registrado sin cuenta) | `AccountConsolidation` (`finance/consolidation`, `ConsolidationFilter`) |
| Cuenta de un pago de cualquier módulo | `money_account_id` (`HasMoneyAccount`) |
| Ingresos (todo lo que entró) | `finance/incomes` (`IncomeFilter`) |
| Planilla interna / rol / empleado | `StaffMember` / `StaffRole` (`salary`, `pay_frequency`, `overtime_hour_rate`) |
| Pago de un período / anticipo / meta con bono | `StaffPayment` (`StaffPaymentIssuer`, `finance/staff_payments#show` = recibo) / `StaffAdvance` / `StaffGoal` (`met`) |
| Asistencia de la planilla interna / hoja de planilla (quincena, mes, acumulado) | `StaffAttendance` (`day_fraction` 1 / 0.5) / `StaffSheet` (`finance/staff_sheet`, `staff_sheet_controller.js`) |

## Modelo de permisos

No hay roles fijos: cada usuario recibe, **por submódulo** (una pestaña de
la barra de cada módulo), permisos separados de ver, crear, editar y borrar
(Fernando, 2026-11-12; antes era por módulo).

- `AppModule::SUBMODULES` (de ahí salen `KEYS` y `PERMISSION_KEYS`) y
  `AppModule::ACTIONS` son la lista canónica de módulos, submódulos y
  acciones. Su orden es el de todos los menús, las tarjetas del Inicio y
  las pantallas de permisos: **Administración va al final** (Fernando,
  2026-10-13). Agregar un módulo = sus submódulos ahí + sus nombres en
  `es.yml` (`app_modules.submodules`) + su namespace de controladores + la
  página de cada submódulo y lo que muestra su Resumen en `ModuleTabs`
  (`PATHS`, `HOMES`).
- Submódulos [CONFIRMADO]: uno por pestaña. Lo que no es pestaña va con la
  suya: abonos a factura → Facturas, pagos a carrero → Carreros, anticipos →
  Compradores, bodegas y traslados → Inventario, lugares y gastos de
  procesamiento → Procesos, tipos de vehículo → Vehículos, todo lo de una
  planilla → Planillas, abonos e impresos → Préstamos, arqueos y
  transferencias → Cuentas, otros ingresos → Ingresos, roles, anticipos y
  pagos de la planilla interna → Planilla interna. Gastos e inversiones
  son el mismo registro con dos permisos (`ExpensePolicy`, por `kind`).
  Reportería tiene uno solo. Usuarios, Auditoría, Configuración del sitio,
  Documentos privados y Fusionar personas siguen siendo **solo de
  administradores** y el Respaldo del usuario 1: no son submódulos.
- `Permission` es una fila por `(user, module_key, submodule_key)` con
  cuatro banderas booleanas. Índice único en `[user_id, module_key,
  submodule_key]`. La migración `AddSubmoduleKeyToPermissions` copió a cada
  submódulo lo que el usuario tenía en el módulo (nadie ganó ni perdió).
- `User#can?(clave, action)` es el único punto de decisión. La clave es
  `"trading.invoices"` (ese submódulo) o `"trading"` (**cualquiera** de sus
  submódulos: el módulo se abre a quien ve al menos una pestaña). Usa la
  del submódulo para todo lo que muestra datos; la del módulo solo para
  abrir el módulo (menú, tarjetas, su Resumen, en vivo).
- `User#admin` da acceso completo y es quien administra usuarios.
- **Lo propio** (Fernando, 2026-11-13) [CONFIRMADO]: los administradores
  ven todo; **quien no es administrador ve y trabaja solo lo que él
  registró** (`created_by`): compras, facturas, abonos, pagos a carreros,
  préstamos y abonos, salidas, lotes, ventas y cobros, anticipos, gastos e
  inversiones, otros ingresos, transferencias, arqueos, planillas y sus
  pagos y gastos, procesos y sus gastos, traslados, entradas de insumos y
  la planilla interna (`OwnedRecord`, incluido en esos modelos). Aplica en
  listas (`ApplicationPolicy::Scope#resolve` con `visible_to`), detalles y
  acciones (`ApplicationPolicy#can?` con `OwnedRecord.visible?`: lo suyo, o
  lo que está dentro de algo suyo, `OwnedRecord::PARENTS`), Resumen de cada
  módulo, Inicio, Tareas pendientes, cierres diarios, pantallas de cobro,
  estados de cuenta, ficha del productor, reportes y Movimientos/Ingresos
  (`MoneyMovements` con `owner:`). **Solo sobre lo suyo**: factura sus
  compras, abona a sus préstamos, vende sus salidas, arma lotes con sus
  facturas. Dentro de un registro suyo se ve todo lo que tiene (abonos de
  otro a su préstamo). **Se comparten** los catálogos (personas,
  productores, zonas, compradores, insumos, cuentas, carreros) y **son del
  negocio completo** el inventario de café e insumos, el kárdex y los
  saldos y estados de cuenta de las cuentas (y el saldo de carreros y
  anticipos de compradores). Fuera de una solicitud (`Current.owner` vacío)
  todo es global. Lo nuevo con datos del negocio que alguien registra
  lleva `created_by` e `include OwnedRecord`, y sus resúmenes usan
  `owned`/`visible_to`.
- Las políticas de Pundit heredan de `ApplicationPolicy`, declaran su
  `module_key` **y su `submodule_key`** y delegan todo a `User#can?`
  (`spec/models/app_module_spec.rb` revisa que toda política declare uno;
  solo los Resumen y «Nueva salida» van sin él). No metas lógica de
  permisos en controladores ni vistas: pregunta a la política.
- **Lo que cruza pestañas pide la suya**: cada cifra, pendiente, deuda y
  actividad del Inicio (`Dashboard::PENDING`, `Dashboard#can?`), cada
  fuente de dinero (`MoneyMovements::MODULES`), cada reporte
  (`Report.permission_keys`, `readable_by?`), los buscadores
  (`PickerSearchPolicy`), las fichas de «Nueva compra» y «Nuevo préstamo»
  (`card?`: van con Compras y Préstamos) y el pago con café (ver Compras y
  crear en Préstamos).
- **La barra de cada módulo muestra solo las pestañas que el usuario ve**
  (`can_read?`). **Su Resumen muestra solo las partes de esas pestañas**; si
  no tiene nada para él, el módulo abre en su primera pestaña
  (`ModuleTabs#module_home_or_first_tab`) y «Resumen» no sale en la barra.
- La pantalla de permisos (Administración → Usuarios) tiene una fila por
  pestaña, agrupadas por módulo; la fila del módulo («Todo el módulo») marca
  o quita una columna en todas sus pestañas y se ve a medias si solo algunas
  la tienen (`permission_matrix_controller.js`). En los specs,
  `create(:permission, module_key:)` sin `submodule_key` da el módulo entero.
- **«Copiar permisos de otro usuario»** (Fernando, 2026-11-18): en el
  formulario del usuario, elegir a otro usuario activo marca las mismas
  casillas y quita las demás (`permission_copy_controller.js`); no se
  guarda hasta «Guardar».
- `ApplicationController` tiene `after_action :verify_authorized`: una acción
  que olvide autorizar **falla**. Eso es intencional.

### Reglas de usuarios

- Solo un administrador crea usuarios. **No existe registro público**, y hay un
  spec que lo verifica.
- Los usuarios se **desactivan, nunca se borran** (conserva el rastro de sus
  registros). Un usuario inactivo no puede iniciar sesión ni continuar una
  sesión abierta.
- **No se puede desactivar ni quitar `admin` al último administrador activo.**
  Validación en `User`, con mensaje en español.
- La recuperación de contraseña la hace un administrador desde el panel
  (`reset_password`). El flujo por correo del generador de Rails está
  **desconectado del `routes.rb`** porque no hay servicio de correo; los
  archivos se conservan con un comentario.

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

**Administración amplía** (Fernando, 2026-10-14), con los permisos de
Administración (no los de cada módulo):
- **Fincas** (`administration/farms`, `Administration::FarmPolicy`) y
  **Zonas** (`administration/zones`, `Administration::ZonePolicy`): listas,
  detalle, crear, editar y borrar **solo lo que nada usa** (una finca con
  compras o planillas se desactiva; una zona con personas o compras se
  queda). Reusan los formularios de Fincas y Compra de café (`namespace:`).
- El detalle de una persona productora muestra **su ficha de productor**
  (tipo, clave IHCAFE, QQ, compras, facturas y sus fincas) y «Editar
  productor» (`administration/producers#edit`, el formulario del
  productor, `Administration::ProducerPolicy`).
- **Fusionar personas** (`PersonMerge`, `administration/person_merges`,
  **solo administradores**: no se deshace): para la misma persona
  registrada dos veces. Se elige a la otra y cuál queda; después, **dato
  por dato**, qué valor se conserva (nombres, DNI, RTN, teléfono, correo,
  zona, dirección, ubicación, foto; tipo y clave IHCAFE si las dos son
  productoras). Por defecto queda el de la principal, salvo que solo la
  otra lo tenga. Todo lo de la otra pasa a la principal: roles, compras,
  facturas, fincas (**las del mismo nombre se juntan en una**: sus compras
  y planillas pasan a la que queda, que llena lo que le falte), préstamos y
  su lugar en planillas; luego la otra **se borra**. **No se fusionan dos
  personas de la misma planilla.** Todo o nada, y queda en la auditoría
  (acción `merge`, con lo que pasó y qué datos se tomaron de la otra).

## Convenciones de formularios (obligatorias)

**1. Los campos obvios se validan en el modelo y en el formulario.** Nombres,
DNI, RTN, teléfono y correo usan un formato de `FieldFormats`
(`app/models/field_formats.rb`):

```ruby
validates :dni, field_format: :dni                                    # modelo
form.text_field :dni, **field_format_attributes(Person, :dni, :dni)   # vista
```

El formulario lleva `data: { controller: "form-validation" }` para que el
navegador muestre los mensajes en español. Los mensajes viven en `es.yml` bajo
`errors.messages`. Formato nuevo = una entrada en `FieldFormats::REGISTRY` + su
mensaje. Reglas actuales:

| Campo | Regla | Se guarda |
| --- | --- | --- |
| Nombres / apellidos | Letras, espacios, `'`, `.`, `-` | Sin espacios repetidos |
| DNI | 13 dígitos | Solo dígitos (se aceptan guiones y espacios) |
| RTN | 14 dígitos | Solo dígitos |
| Clave IHCAFE | `XX-XX-XXXXX`, letras o números (9 + 2 guiones) | En mayúsculas y con guiones (se acepta sin guiones o con espacios) |
| Teléfono | 8 dígitos, `+504` opcional | Solo los 8 dígitos; se muestra `9999-0000` con `format_phone` |
| Correo | Formato de correo | En minúsculas |
| Contraseña | Mínimo 8 caracteres (máx. 72) al crearla o cambiarla; el login no la valida | Cifrada |

Todo campo de un modelo auditado tiene su nombre en `es.yml`
(`activerecord.attributes`), también los `*_id`: sale en etiquetas,
errores y la auditoría; sin él se ve el nombre en inglés («Buyer»).
`spec/models/attribute_names_spec.rb` lo revisa.

Un campo de confirmación usa `confirmation_attributes`: el navegador avisa si
no coincide antes de enviar.

**2. Toda dirección es departamento + municipio + dirección.** El modelo incluye
`HasAddress` (columnas `department_id`, `municipality_id`, `address_line`) y
el formulario renderiza `shared/address_fields`. Sin departamento, la lista de
municipios queda vacía y deshabilitada; al elegirlo se filtra
(`address_controller.js`). Se muestra con `format_address`.

Los 18 departamentos y 298 municipios viven en
`db/data/honduras_divisions.yml` (códigos del SAT, 2023) y se cargan con
`HondurasDivisions.load!` (idempotente), que corre en una migración, antes de
la suite de tests y con `bin/rails honduras_divisions:load` en
`bin/render-build.sh` y `bin/setup`. La migración sola no basta: en una base
nueva `db:migrate` carga `db/schema.rb` y se salta las migraciones. Son datos de referencia: los nombres de lugares son la única excepción
a "el español solo vive en `es.yml`".

**3. El usuario nunca ve una pantalla de error del servidor.** `ErrorHandling`
(incluido en `ApplicationController`) convierte cada error en una alerta en
español (`shared/_flash`, con `role="alert"` y botón para cerrarla).
Avisos y alertas salen como **toasts** abajo a la derecha, encima de la
página (`toast_controller.js`, Fernando, 2026-10-12): entran deslizándose,
se cierran con la ×, y un aviso se va solo a los 7 segundos (con barra de
tiempo; se pausa con el puntero o el foco encima). Viven en `#toasts`, al
final del `<body>` y siempre presente: una página que vuelve a sí misma
(morph tras un formulario) lo empareja por id; dibujados dentro de
`<main>`, el aviso se mezclaba con el encabezado (Fernando, 2026-10-25).
Una alerta de error se
queda hasta cerrarla, para no perder su código de referencia. Los toasts
están **siempre encima de modales y de la guía de ayuda**, y se pueden usar
ahí: son un popover (capa superior del navegador) que vive dentro del
diálogo abierto de más arriba (`toast_region_controller.js`), porque un
modal vuelve inerte lo que queda fuera de él.

| Error | Qué ve el usuario |
| --- | --- |
| Sin permiso, registro inexistente, formulario incompleto | Alerta y vuelve al inicio (páginas) o al formulario (envíos) |
| Página pedida en un formato que no tiene (bots que piden el login como JSON) | 406, no 500 |
| Formulario expirado (CSRF) | Alerta para recargar e intentar de nuevo |
| Error inesperado | Alerta genérica con un **código de referencia** |

- Nunca se muestra el mensaje ni la clase de la excepción. El error completo va
  al log y a `Rails.error` con el mismo código de referencia (los primeros 8
  caracteres del `request_id`).
- Los errores inesperados solo se convierten en alerta si
  `config.x.friendly_errors` está activo: sí en producción, no en desarrollo
  (el desarrollador ve la traza). Los specs lo activan donde lo prueban.
- Una página que falla no redirige a sí misma: se muestra `errors/show` dentro
  del layout. Si hasta eso falla, Rails sirve las páginas estáticas en español
  de `public/` (400, 404, 406, 422, 500).
- No agregues `rescue` en controladores para mostrar errores: agrega el caso
  en `ErrorHandling`.
- **Todo error queda en la auditoría** (`ErrorAudit`, acción `error`,
  Fernando 2026-10-12): usuario, ruta completa, método, pantalla
  (controlador#acción), código (400/403/404/422/500), error, mensaje, código
  de referencia, datos enviados (filtrados), de dónde venía, navegador y, en
  5xx, las líneas del código donde falló, en `audit_events.details`. Los de
  usuarios con sesión se guardan todos; de visitantes sin sesión solo los
  5xx (los bots que prueban direcciones no llenan la auditoría). Auditar
  nunca rompe la respuesta. Lo que no llega a un controlador (dirección
  inexistente, fallo en un middleware) pasa por `config.exceptions_app`,
  que lo audita y sirve la página estática en español de `public/`.
- **Dirección que no existe**: la ruta comodín al final de `routes.rb`
  (`ErrorsController#not_found`, que no tapa `/rails/...` ni las rutas que
  agregan las gemas después) la convierte en aviso en español «La página
  que buscas no existe», de vuelta al inicio y auditada, en todos los
  ambientes (también en desarrollo, en vez de la página de error de Rails).
- **Con la sesión iniciada**, la página de inicio de sesión lleva al inicio
  (`SessionsController#redirect_signed_in`). En los specs, `sign_in` cierra
  la sesión abierta antes de entrar con otro usuario.
- Un **502/503 de Render** (la app no respondió: despliegue, caída, memoria)
  lo sirve el proxy de Render: la app no puede cambiar esa página ni
  auditarla, porque la petición nunca le llega. Se reduce configurando el
  Health Check Path `/up` en Render.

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

**5. Listas, detalles y ventanas.**

- **Modal reutilizable**: el layout tiene un `<dialog>` con el Turbo Frame
  `modal` (`ModalSupport`, `modal_controller.js`). Un enlace con
  `modal_link_to` / `detail_button` abre su página ahí; la página usa el layout
  `modal` sin navegación. `page_link_to` sale del modal a página completa.
  Los modales se apilan: un `modal_link_to` dentro de un modal abre el
  siguiente (`modal_2`, `modal_3`, `ModalSupport::MODAL_FRAMES`) encima, sin
  perder el de abajo (p. ej. "Nueva zona" desde "Nuevo productor").
  Un modal (y la guía de ayuda) se cierra al tocar el fondo **solo si el
  clic empieza y termina en el fondo**: seleccionar texto en un campo y
  soltar afuera no lo cierra ni pierde lo escrito (Fernando, 2026-10-12).
- Al guardar desde el modal, el controlador llama `close_modal_with`: cierra el
  modal y refresca la página de atrás con el aviso. Si el modal se abrió desde
  un campo (`picker=1`), en vez de refrescar emite un evento de ventana
  (`producer:created`, `zone:created`) y el campo agrega y selecciona la nueva
  opción, sin perder lo ya escrito en el formulario.
- En listas, el detalle se abre con el botón **"Detalle"** en el modal; nunca
  con el id o el nombre subrayado. **Un clic en cualquier parte de la fila**
  (o de su tarjeta) hace lo mismo que su botón (Fernando, 2026-10-12):
  `row_link_controller.js` en el `<body>` busca en la fila el enlace con
  `data-row-link` (`detail_button` ya lo trae; un «Abrir» lo agrega a
  mano) y deja en paz los controles propios de la fila. El botón se queda. Los botones "Cancelar" usan `cancel_button`
  (cierra el modal si está dentro de uno).
- **Toda lista tiene filtros y paginación**: una subclase de `ListFilter`
  (`field :q, :text`, `:date`, `:id`, `:choice`) + `render layout:
  "shared/filters"` con `filter_text_field` / `filter_date_field` /
  `filter_select` + `shared/pagination`. Los valores inválidos se ignoran.
  Dentro del bloque de filtros usa claves de traducción completas, no `t(".x")`.
- **Toda columna se ordena** (Fernando, 2026-10-13), salvo la de acciones.
  - **Listas por páginas** (las de `ListFilter`): ordena el servidor, sobre
    **toda** la lista filtrada. El filtro declara cada columna con `sorts`
    (SQL; `text(...)` para texto en orden español sin mayúsculas ni
    acentos, con ICU `es-x-icu` si la base lo tiene; `joins:` si hace
    falta; `ruby:` para valores calculados como el saldo de un préstamo,
    que carga todos los registros filtrados). Los encabezados usan
    `sort_th(label, :key, sorting)` (`TableSortHelper`): suben, bajan y
    vuelven al orden propio de la lista. `?sort=&dir=` viaja en
    `to_params` (página siguiente, etiquetas) y en campos ocultos con
    `form=` que dejan el orden al cambiar un filtro. Responden dentro del
    frame de la lista (`list_frame`, o el frame que ya tenía), sin
    recargar; en un modal no cambian la URL. Ordenar no es un filtro: no
    sale en las etiquetas. Lista nueva = su `sorts` + `sort_th`; un spec
    (`spec/requests/list_sorting_spec.rb`) recorre cada lista, cada
    columna y ambas direcciones.
  - **Tablas que muestran todas sus filas** (detalles, recibos de planilla,
    datos de un gráfico): ordena el navegador (`data-controller=
    "table-sort"`, `table_sort_controller.js`). Lee fechas `dd/mm/aaaa`,
    números y dinero; `data-sort-value` en la celda manda sobre el texto;
    `data-sort="false"` en el `th` lo deja fijo (la firma). Una tabla
    compartida (compras, facturas, préstamos, planillas) ordena en el
    servidor si recibe `sorting:` y en el navegador si no
    (`table_sort_data`).
  - Sin orden: formularios (permisos, asistencia), impresos (factura,
    cierre diario) y el mapa de calor de Reportería, que ya ordena a su
    manera.
- **Scroll infinito, nunca «Anterior / Siguiente»** (Fernando,
  2026-10-13): `shared/pagination` deja al final de la lista un ancla
  (`data-infinite-list-anchor`) con «Cargar más», que pide la página
  siguiente al acercarse a la pantalla (`infinite_list_controller.js`).
  Pide la misma URL con `page=N+1` (con `frame:`, solo ese frame) y agrega
  sus filas: el n-ésimo `tbody` o lista de `.data-card` antes del ancla,
  dentro de su padre, recibe las filas del n-ésimo de la página nueva. Una
  fila con un id que ya está en la página no se repite. Sin endpoint
  propio: la página normal sirve. Reportería sigue con su turbo stream.
- **Tablas que se ven completas**: se adaptan al ancho de su contenedor (sirve
  igual en página y en modal) con consultas de contenedor de Tailwind
  (`@container`, `@3xl:`…): en angosto, tarjetas (`.data-card`); en medio, las
  columnas clave; en ancho, todas. La columna de acciones usa `.cell-actions`
  (fija a la derecha, nunca se pierde al desplazar). Los detalles largos
  (observaciones) van solo en la pantalla de detalle.
- **Filtros en celular**: se pliegan si no hay ninguno activo
  (`collapsible_filters_controller.js`); "activo" = distinto del valor por
  defecto.
- **Orden**: toda lista muestra primero lo más reciente (`newest_first`,
  definido en `ApplicationRecord`; compras por fecha y hora de compra, facturas por
  número). Las listas desplegables y el buscador de productor, que sirven para
  elegir por nombre, se quedan en orden alfabético. Excepción: el cierre diario
  agrupa canceladas, luego pendientes de pago, luego sin facturar (más
  recientes primero dentro de cada grupo).
- **Guías de ayuda (`HelpGuide`)**: toda pantalla tiene un botón "?"
  (`help_guide_button`) que abre su guía en un panel lateral propio
  (`<dialog id="help-guide">`), distinto del modal y encima de él si ambos
  están abiertos. Va en la navegación, junto a la × del modal y en el login.
  El texto vive en `es.yml` bajo `help_guides.screens.<ruta del controlador>.<acción>`
  (`new`/`create`/`edit`/`update` usan `form`), con `title`, `summary`,
  `steps` y `tips` opcionales. **Pantalla nueva = su guía**: un spec falla si
  una ruta GET no la tiene. Procesos que cruzan pantallas van en
  `help_guides.processes` y se ponen con
  `help_guide_button HelpGuide.process(:nombre), label: true` donde ocurre
  el proceso (Fernando, 2026-10-18: en todos los módulos): etapas de la
  compra, abonos a factura, carreros, pago con café, interés y score del
  préstamo, pagar un período, corte por lata, varios roles y préstamos en
  planilla, fusionar personas y filtros guardados
  (`spec/requests/process_guides_spec.rb`). Las guías solo
  describen lo que el sistema ya hace; nunca reglas de negocio abiertas.
- **Ancho de página**: el contenido llega a `max-w-[96rem]` para
  aprovechar monitores anchos; `form_surface_class` limita los formularios
  cortos a `max-w-5xl` salvo que pidan otro ancho. Los formularios de
  trabajo diario (nueva compra, facturar compras) usan todo el ancho con
  una columna lateral fija a la derecha (`@container` + `@5xl:`), que deja
  a la vista el cálculo o el pago y el botón de guardar. Los detalles con
  datos al lado (pesadas, ficha del productor) usan una columna lateral en
  `xl`/`lg`.
- **Barra del módulo**: cada módulo tiene su `_nav` (también
  `administration/_nav`, con lo que el usuario puede ver), que empieza con
  `shared/module_title` (ícono + nombre). No hay encabezado grande aparte.
  Se distingue del menú principal (Fernando, 2026-10-12): el principal son
  píldoras en una barra flotante; la del módulo (`.subnav`) es una banda
  plana con **pestañas subrayadas** (la actual en negrita con línea
  gruesa), el nombre del módulo fijo a la izquierda al desplazar en el
  celular (`.subnav-title`) y su acción principal aparte al final
  (`.subnav-action`). **Más clara** (Fernando, 2026-10-25: «muy opaca»):
  la banda es una tarjeta clara con borde y sombra suave sobre el fondo,
  las pestañas en texto más oscuro y la actual con tinte café suave.
- **Consultas sin recargar la página** (Fernando, 2026-10-12): filtrar,
  ordenar una columna, agrupar, cambiar de período o de reporte y cargar
  más **nunca recargan la página**: responden dentro de su Turbo Frame, con
  `data-turbo-action="advance"` para que la URL (y el botón atrás) sigan la
  consulta. `shared/filters` recibe `frame:` para apuntar al frame en vez
  de `_top`. Las respuestas a un frame que no es modal usan el layout
  `turbo_rails/frame` (`ModalSupport`). `frame_scroll_controller.js`
  mantiene la posición mientras el frame se reemplaza, y lo que no cambia
  con la consulta se conserva con `data-turbo-permanent` (los gráficos al
  ordenar). Cada caso lleva un system spec que comprueba que el `<body>` no
  se reemplazó. Aplica a Reportería y a las listas de Compras y Facturas;
  es la regla para pantallas nuevas.
- **Listas con filtros en vivo** (Compras y Facturas, Fernando, 2026-10-12;
  **todas las listas con filtros**, Fernando, 2026-10-18: personas,
  usuarios, zonas, fincas, auditoría, productores, carreros, préstamos,
  estados de cuenta, insumos, categorías de gastos, planillas). Las listas
  sencillas ponen arriba de sus resultados `live_list_status(@filter,
  campo: opciones o lambda)`: cuántos hay (`ListFilter#total_count`, que
  cuenta lo filtrado tras `#results`) y una etiqueta por filtro activo (la
  búsqueda `q` sale como «Búsqueda: «…»»). **La búsqueda por persona** de toda
  lista (`Person.search`: préstamos, estados de cuenta, personas,
  productores, compras, facturas, carreros, planillas, reportes) busca
  **cada palabra** en nombres y apellidos **sin mayúsculas ni tildes**
  («ana mejia» encuentra a Ana Mejía) y los números también en DNI y RTN,
  como el buscador al escribir (Fernando, 2026-11-14: antes el nombre
  completo o sin tilde no encontraba nada). `spec/system/live_lists_spec.rb`
  las recorre.
  `shared/filters` con `live: true` y `frame:`, dentro de un elemento con
  `live_filter_controller.js`. Sin botón «Filtrar»: listas, fechas y
  casillas aplican al cambiar; la búsqueda, 350 ms después de dejar de
  escribir. El formulario queda **fuera** del frame de resultados (no se
  pierde el foco ni lo que se escribe); dentro van `shared/filter_status`
  (cantidad, períodos rápidos `quick_periods` y etiquetas `filter_chips`
  con su × y «Limpiar todo»), el resumen y la tabla. Períodos y × cambian
  campos del formulario y lo envían: el formulario es la única verdad.
  `ListFilter#to_params` conserva un campo vaciado a propósito ("") para
  que la página siguiente no vuelva a su valor por defecto.
  El frame de resultados lleva **`target: "_top"`**: sus enlaces (abrir,
  asistencia, pagar) van a la página completa, y solo la paginación
  (`shared/pagination` con `frame:`, que pide solo el frame) y las
  etiquetas apuntan al frame con
  `data-turbo-frame`. Sin eso, un enlace a otra página da «Content missing».
- **Buscador al escribir** (Fernando, 2026-10-18: «que al escribir más de 3
  caracteres se muestre un dropdown con los resultados»): un campo que
  elige de una lista que crece (productor de la compra o dueño de la
  finca; persona del préstamo o de la fusión; colaborador de la planilla)
  **no carga la lista con el formulario**. `record_picker_controller.js`
  (con `shared/_record_picker_search` y `record_picker_data(:tipo,
  selected:, missing_message:)`) pide `picker_search/:kind?q=` (JSON,
  `PickerSearch`: 20 por vez, con «hay más») desde 3 caracteres, 250 ms
  después de dejar de escribir, y muestra los resultados debajo: clic, o
  flechas y Enter. Escribir o pegar la etiqueta completa la elige sola.
  Busca cada palabra en nombres y apellidos sin mayúsculas ni acentos, y
  números en DNI y RTN (`Person.picker_search`); productores también por
  clave IHCAFE. Cada resultado trae lo que el formulario usa
  (`PickerSearch.data`: zona, fincas, datos faltantes). Quién busca:
  `PickerSearchPolicy` (quien puede abrir un formulario que elige ese
  tipo). En los specs, `pick_record(campo, etiqueta)` espera a que quede
  elegido. Listas cortas (zonas, carreros, insumos) siguen siendo
  desplegables.
- **Ruta de navegación en todos los módulos** (Fernando, 2026-10-18, como
  en Fincas): `shared/_breadcrumbs` con `ModuleBreadcrumbsHelper` en los
  detalles a página completa: compra y factura van por su productor
  (Productores › productor › …), el préstamo por su estado de cuenta, cada
  recibo por lo que pagó, el carrero, la persona, el usuario y la finca de
  Administración. En el modal no sale (tiene «Atrás»).
  `spec/requests/breadcrumbs_spec.rb`.
- **Pestañas en los detalles** (`shared/_tabs` o `shared/_tab_bar` +
  `tab_panel`, `tabs_controller.js`, cambian sin pedir al servidor):
  estado de cuenta (préstamos / historial), carrero (compras / pagos) y
  persona (datos / productor / carrero). En papel salen todas.
- **Cambios sin guardar** (Fernando, 2026-10-18, como en la asistencia):
  Nueva compra, Nuevo préstamo, Facturar compras, Pagar período y la tarea
  llevan `unsaved-changes` (`unsaved_changes_actions`): con cambios, salir
  de la página **o cerrar la ventana** (×, fondo, Escape, «Atrás»;
  `modal_controller.js#mayLeave`, por `data-dirty`) pregunta antes.
  Refrescar la misma página (al guardar algo en el modal) no pregunta.
- **Fotos en las listas** de personas (personas, productores, préstamos,
  estados de cuenta, empleados de planilla): `with_avatar(person)`; las
  iniciales las dibuja el CSS (`.avatar-initials`), así el texto de la
  celda sigue siendo el nombre. Precarga `photo_info`.
- **Filtros**: los campos se acomodan por ancho (`auto-fill`, mínimo
  12rem) y el botón «Filtrar» va en la misma fila cuando cabe.
- **Listas desplegables**: nunca con la primera opción en blanco. Campo
  opcional: "Sin … asignado" (`shared.select.*`). Campo obligatorio: "Selecciona
  …". Filtro: "Todos".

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
- Decisiones de implementación, **pendientes de confirmar**: el cierre no
  exige que la lista esté completa (basta marcar que se revisó); lo
  registrado después sobre algo de un día cerrado (pago, llegada, cobro)
  sí entra con la fecha de hoy.

## Comandos

```bash
sudo service postgresql start   # si systemd no está activo en WSL
bin/dev                         # servidor + Tailwind en watch
bundle exec rspec               # suite completa
bundle exec rspec spec/policies # solo políticas
bundle exec rspec spec/system   # pantallas con JavaScript (requiere Google Chrome en WSL)
bin/rails db:migrate
bin/rails db:seed               # requiere ADMIN_NAME, ADMIN_EMAIL y ADMIN_PASSWORD
bin/rails demo:seed             # datos ficticios para la demo (no en producción)
bin/rails demo:reports          # un año ficticio de operación (sep 2025 a hoy) para ver los reportes; tarda ~2 min
bin/prod-data-tolocal           # reemplaza la base local con los datos de producción (y aplica las migraciones locales); la URL vive solo en ~/.config/compraventacafe/production_database_url (chmod 600), nunca en el repo
bin/rubocop
bin/brakeman --no-pager
```

**Todo cambio lleva specs** (Fernando, 2026-10-12). Lo que pasa en pantalla
con JavaScript (controladores Stimulus) se prueba con un system spec en
`spec/system/` (`type: :system`, `sign_in_as(user)`, ver
`spec/support/system.rb`), incluidos casos como vaciar un campo. Chrome se
instala una vez en WSL; `BROWSER_PATH` apunta a otro si hace falta. El
concern de direcciones se llama `HasAddress` porque `Addressable` es una gema
que trae Capybara.

El primer administrador se crea con `db:seed` leyendo `ADMIN_NAME`,
`ADMIN_EMAIL` y `ADMIN_PASSWORD` del entorno. Nunca se escriben credenciales en el repo.

## Interfaz

- Responsive desde el inicio, en todas las pantallas.
- Estilo híbrido: *clay* (esquinas muy redondeadas, dos sombras) en navegación,
  tarjetas y botones; tablas y formularios de datos **planos**, porque el sistema
  maneja tablas de dinero, planillas y reportes.
- La paleta vive como tokens `@theme` en `app/assets/tailwind/application.css`.
  Es el único lugar a editar cuando se defina la paleta real; la actual es
  provisional. Tipografía: Inter, alojada en la app (`app/assets/fonts`), sin
  servicios externos.
- **Tema navideño** (Fernando, 2026-11-15: «muy gentil»), del **15 de
  noviembre al 7 de enero** (`HolidaySeason.christmas?`): el `<body>` lleva
  `christmas`; cuelga una línea de lucecitas de la navegación (arriba o del
  panel lateral, `.holiday-garland`) y un arbolito con «¡Felices fiestas!»
  sale bajo el saludo del Inicio y en el inicio de sesión
  (`HolidayHelper#holiday_greeting`). Los formularios de página completa
  (el recuadro de `form_surface_class`: Nueva compra, Nuevo préstamo,
  Facturar compras…) se decoran como una puerta navideña (Fernando, con una
  foto): guirnalda de pino con flores de Pascua arriba, un moño rojo en
  cada esquina y lucecitas cálidas por los lados (`.holiday-frame`, dibujos
  SVG en el CSS), por fuera del borde, nunca sobre un campo. Brillan suave, quietas con
  `prefers-reduced-motion`, nunca en papel.
- **Ícono del navegador** (provisional, un grano de café en el café de la
  paleta; Fernando 2026-10-14): `public/icon.svg` es el original y de él
  salen `icon.png` (512), `favicon.ico` (16/32/48) y
  `apple-touch-icon.png` / `apple-touch-icon-precomposed.png` (180, sin
  esquinas transparentes: iOS las redondea). Los navegadores piden estos
  nombres aunque la página no los enlace; si faltan, cada visita deja un
  404 en la auditoría (`spec/requests/icons_spec.rb`). Cuando llegue el
  logo del cliente, se reemplazan los cinco y se sube el `?v=` de sus
  enlaces en el layout (`public/` va con caché de un año).
- **Componentes de estilo** (úsalos en vez de repetir clases): `btn`,
  `btn-primary`, `btn-sm` (píldoras clay); `nav-pill` / `nav-pill-active`
  (vía `nav_link_class`; dentro de `.subnav` el activo va en tono suave);
  `glass` (encabezado fijo translúcido); `tile` (tarjeta que enlaza, con
  `shared/_tile` e `icon`); `stat` (cifras: la de su `dd` **nunca se
  parte en dos líneas** y achica la letra con el ancho de la tarjeta,
  `container-type` + `cqi`; Fernando, 2026-11-13); `panel` (contenedor plano de
  tablas, detalles y filtros); `data-table`, `data-card`, `cell-actions`;
  `field-label`, `field-input`; `badge` + `badge-success` / `badge-danger` /
  `badge-neutral`; `empty-state`; `link`; `flash-notice` / `flash-alert`;
  `modal`; `toast` (avisos flotantes, en `shared/_flash`). Los mensajes
  dentro de la página (errores del formulario, avisos de contexto) siguen
  con `flash-notice` / `flash-alert`. Los formularios de página completa
  usan `form_surface_class`.
- Íconos: `icon(:nombre)` (`IconsHelper`), decorativos y ocultos a lectores
  de pantalla; el texto al lado lleva el significado.
- Impresión: `print:` oculta lo interactivo y las tablas se compactan en
  papel. **Original y copia siempre en hojas separadas** (factura, recibos
  de abono a factura, de abono a préstamo y de pago a carrero; Fernando,
  2026-10-16): la copia va en un contenedor con `print:break-before-page`,
  y `spec/requests/printables_spec.rb` lo revisa en cada uno. **Todo impreso
  empieza con `shared/_print_letterhead`** (logo, nombre y ubicación del
  negocio; a la derecha qué documento es, número, ORIGINAL/COPIA y estado):
  facturas, recibos de pago y de abono, planilla de pago, cierre diario,
  estado de cuenta y reportes. Reglas globales en `@media print`
  (`application.css`): nunca se imprimen botones, ayuda, etiquetas, toasts
  ni la barra de guardar; tarjetas y paneles planos con línea fina; las
  insignias llevan borde (se leen aunque el navegador no imprima fondos);
  `print-exact` conserva los colores del logo. Un spec revisa el
  encabezado en cada impreso (`spec/requests/printables_spec.rb`).
  **Nada se corta en papel** (Fernando, 2026-11-29: el estado de cuenta
  perdía su historial desde la segunda hoja): las pestañas ocultas se
  imprimen con una regla **dentro de `@layer base`** (el `[hidden]` de
  Tailwind es `!important` en esa capa y le gana a uno fuera de ella); lo
  que se desplaza en pantalla (`overflow-*`, `max-h-*`) se imprime
  completo; las celdas de las tablas se ajustan al ancho de la hoja y una
  fila no se parte; con una ventana abierta se imprime **la de más
  arriba, completa**, y no la página de atrás.
- `raise_on_missing_translations` está activo en desarrollo y test: una clave
  que falte en `es.yml` rompe la página o el spec.
- El nombre del negocio, su ubicación, su RTN y su logo se configuran en
  Administración → Configuración del sitio (`SiteSetting`, solo
  administradores) y se leen con `business_name`, `business_location`,
  `business_rtn` y `business_logo` (`SiteHelper`). El RTN es opcional (14
  dígitos, como el de una persona) y sale en las facturas y en la remisión
  de las salidas, bajo el nombre y la ubicación (`shared/_print_letterhead`
  con `rtn: true`; Fernando, 2026-10-15). El propietario y dos teléfonos
  (opcionales, `business_owner`, `business_phones`) salen solo en la
  remisión (`contact: true`, Fernando, 2026-11-12). Mientras no se guarde, salen de
  `es.yml` (`negocio.*`). El logo se guarda en la base (no hay
  almacenamiento de archivos en el servidor), se sirve en `/site_logo`
  (público, por el inicio de sesión) y solo acepta PNG, JPG, WebP o GIF
  de hasta 1 MB, revisados por su contenido; SVG no.
- Locale `:es` únicamente. Zona horaria `America/Tegucigalpa`.
- **Toda fecha dice su día** (Fernando, 2026-11-13): «Lun 13/11/2026»,
  «Jue 13 de noviembre de 2026», «Mié 14 de oct 10:05»
  (`date.formats` / `time.formats` en `es.yml`, `abbr_day_names` con
  mayúscula). El CSV de reportes y el texto de los documentos privados
  usan `plain` / `long_plain`, sin día. `table_sort_controller.js` lee
  fechas con o sin el día.
- **Libras brutas primero, netas al lado** (Fernando, 2026-11-13): donde se
  muestran libras netas salen antes las brutas (`format_gross_net`,
  «1,000.00 lb brutas · 487.06 lb netas»; en tablas, brutas arriba y
  «X netas» debajo, o columnas brutas antes de netas): facturas, salidas y
  sus totales, tarjetas de inventario, café por compra o proceso del
  inventario, venta e impreso de venta, cierres, Resumen de
  Comercialización, Inicio y los reportes de facturas y salidas.
  `format_gross_net` deja cada mitad en una línea y **pasa las netas abajo
  donde no caben a la par** (`.gross-net`, Fernando, 2026-11-14: rompían
  las tarjetas de Salidas).
- **Montos con comas al escribir** (Fernando, 2026-11-14, `thousands.js`,
  global): todo campo decimal que puede llegar a mil (`inputmode="decimal"`,
  `step` distinto de `any`, sin `max` o con `max` ≥ 1,000: montos, precios,
  libras; no porcentajes, rendimientos ni coordenadas) pasa a campo de texto
  que muestra «12,345.67». Su `value` en JavaScript da el número sin comas
  (los demás controladores y los specs no cambian), el formulario lo manda
  sin comas (evento `formdata`) y el script revisa mínimo, máximo y
  decimales (mensajes en `shared.thousands`). Para enfocar uno, busca
  `input[type=number], input[data-thousands]`.

## Módulos

| Clave | Estado |
| --- | --- |
| `administration` | Usuarios y permisos por pestaña de cada módulo, auditoría, configuración del sitio y documentos privados (solo administradores); respaldo de datos (solo el usuario con id 1); personas, clientes y colaboradores, con su ficha de productor; fincas y zonas (cada una con su permiso); fusionar personas (solo administradores) |
| `sales` | Comercialización: salidas de vehículos con báscula local y del comprador, ventas por libra o por quintal (120 lb por defecto, ajustable por venta) con cobros por abonos, compradores, inventario por estado del café con kárdex y cierre diario |
| `finance` | Control financiero: cuentas (caja y bancos) con saldo y estado de cuenta, ingresos, gastos e inversiones con categoría de dos niveles y comprobante, otros ingresos, transferencias, presupuesto mensual, la planilla interna del negocio (roles, anticipos, horas extra, metas y bonos) y el libro único de movimientos de todos los módulos |
| `trading` | Demo: zonas, productores (con pestañas y QQ por temporada), carreros con su comisión y pagos con recibo, compras con cálculo por estado del café y anulación, facturas imprimibles (original y copia) con estado de pago, cierre diario |
| `farms` | Fincas, planillas por día, por obra y de corte por lata, con roles y salarios, asistencia o latas por día, pagos por período (semanal, quincenal, mensual) con descuento a préstamos, planilla de pago imprimible y gastos por planilla |
| `loans` | Préstamos en efectivo, insumos o mixtos a cualquier persona con interés simple, catálogo de insumos, abonos (también con café desde una compra o descontados en planilla) con recibo imprimible, estados de cuenta con historial crediticio y score de pago; cobrar con café, calendario de cobro, cartera por tramo y zona, préstamos por cosecha, cierre diario y simulador |
| `reports` | Una pantalla para todos los reportes del sistema (compras, facturas, productores, préstamos, abonos, insumos, planillas, pagos por empleado, latas, gastos, rendimiento de fincas, personas y entradas/salidas de dinero) con filtros, cifras comparadas, gráficos, tabla con carga continua, reportes sugeridos, filtros guardados por usuario y exportación CSV |

## Seguridad y carga (Fernando, 2026-10-12)

- **Límite por IP delante de la app** (`rack-attack`,
  `config/initializers/rack_attack.rb`): 3,000 solicitudes por 5 minutos por
  IP (alto: la oficina sale por una sola IP de Starlink; no cuentan assets,
  logo ni `/up`), y una IP que pide direcciones de ataque (`/wp-admin`,
  `.env`, `.php`…) 3 veces en 10 minutos queda bloqueada 1 hora. Responde
  429 con `public/429.html` en español. En los tests está apagado;
  `with_rack_attack` lo enciende (`spec/support/rate_limits.rb`).
  **Sin precarga al pasar el puntero** (Fernando, 2026-10-15: salía mucho
  el 429): `<meta name="turbo-prefetch" content="false">` en el layout,
  porque Turbo 8 pedía cada enlace sobre el que se detenía el puntero, y
  toda la oficina comparte el límite. **Carga al presionar** (Fernando,
  2026-10-18: que siempre se sienta rápida): `instant_click.js` enciende
  esa precarga solo para el enlace sobre el que **se presiona** el botón
  del mouse; el clic usa esa misma petición (una por clic, como antes) y
  se ganan los ~100–200 ms entre presionar y soltar.
- **Cloudflare va delante** de `comreydavid.com` (Fernando, 2026-10-16):
  sin más, `remote_ip` era el servidor de Cloudflare, compartido entre
  usuarios y bots, y el bloqueo de un bot que buscaba `/.env` dejaba a
  la oficina con 429 una hora (era la causa real, no Starlink).
  `config/initializers/trusted_proxies.rb` confía en los rangos publicados
  de Cloudflare: `remote_ip` es la IP real del visitante para rack-attack,
  el límite del login y la auditoría. Si Cloudflare publica rangos nuevos,
  se agregan ahí.
- **Límite por usuario en pantallas caras**
  (`ApplicationController.rate_limit_per_user`): respaldo 3 por hora, CSV
  de reportes 10 por minuto, gráficos 60 por minuto. Pasado el límite,
  alerta en español (`ErrorHandling#handle_rate_limited`; en un frame, la
  alerta va dentro del frame). El inicio de sesión sigue con 10 intentos
  por 3 minutos por IP.
- Cada límite superado queda en la auditoría **una vez por IP, regla y
  período** (acción `rate_limited`, `RateLimitAudit`), no por solicitud.
- **Caché**: `:memory_store` acotado en producción y en test (lo usan los
  contadores de `rate_limit`, la cotización de `CoffeeMarket` y las cifras,
  gráficos y conteos de Reportería). Los specs lo limpian antes de cada
  ejemplo.
- **Caché de reportes** (Fernando, 2026-10-18): `Report#cached` guarda
  cifras, gráficos y conteo con una clave de reporte, filtros (sin el
  orden ni la página), día, módulos que el usuario ve y `DataVersion`, que
  **todo modelo `Auditable` cambia al confirmar su transacción**: un
  cambio nunca queda tapado por una copia vieja. 30 min como tope. La
  tabla (filas) no se cachea. `spec/reports/report_cache_spec.rb`.
- **Consultas por fila** (N+1): la gema `bullet` avisa en desarrollo y
  **hace fallar** el spec que carga la página en test;
  `spec/requests/query_growth_spec.rb` comprueba que las listas y el
  Inicio no hacen una consulta más por fila. `Payroll#periods_to_pay`
  mira primero qué días tienen trabajo anotado y solo calcula esos
  períodos; `CreditAccount` usa los préstamos precargados.
- **Respuestas comprimidas** (gzip, `Rack::Deflater` en
  `config/application.rb`): páginas, turbo streams, JSON y CSV; imágenes
  y el zip del respaldo van tal cual. **YJIT** lo enciende Rails solo
  (`config.yjit`) si el Ruby lo trae; el log de arranque dice si quedó
  activo (initializer `report_yjit` en `config/application.rb`, después de
  `enable_yjit`; antes se revisaba muy pronto y siempre decía «not
  available», Fernando 2026-10-23): **verificar en Render** que diga
  «YJIT enabled».
- **Tiempo máximo por consulta** en producción: `statement_timeout` 15 s
  (`DB_STATEMENT_TIMEOUT` lo cambia; `bin/render-build.sh` lo pone en 0
  para migraciones y cargas).
- **Bloqueo optimista** (`lock_version`) en compras, facturas, préstamos y
  planillas. Los formularios de compra, préstamo y planilla mandan
  `lock_version`; si alguien guardó antes, no se guarda nada y sale «Alguien
  más guardó cambios…» (`ActiveRecord::StaleObjectError` en
  `ErrorHandling`, auditado como error 409). `lock_version` no entra en los
  cambios auditados.
- **CI** (`.github/workflows/ci.yml`): Brakeman, bundler-audit, importmap
  audit, Rubocop y RSpec (con PostgreSQL 18 y Chrome) en cada push a
  `main`/`staging` y en cada PR; Dependabot semanal.

## Actualizaciones en vivo (Fernando, 2026-10-12)

- Las páginas de Inicio, Compra de café (Resumen, Compras, detalle de
  compra, Facturas, detalle de factura, Cierre diario, Productores y su
  detalle) y Préstamos (Resumen, Préstamos, detalle, Estados de cuenta y las
  pantallas de cobro, salvo el Simulador) se
  **actualizan solas** cuando otra persona cambia los datos. Fincas y
  Reportería no, por ahora.
- Cómo: el modelo incluye `LiveUpdates` y declara `live_updates :trading`
  (o `:loans`); tras cada commit avisa «refresh» a ese canal
  (`broadcast_refresh_later_to`, agrupa ráfagas). La página se suscribe con
  `live_updates_from :trading` (`LiveUpdatesHelper`) y Turbo 8 vuelve a
  pedirla y aplica solo lo que cambió (morph, conserva el scroll). Por el
  canal no viaja ningún dato: cada usuario recibe la página con sus
  permisos. Quien hizo el cambio no se recarga dos veces (request id).
- Avisan: `Purchase` (también a `sales`), `Invoice`, `InvoicePayment`, `Producer`, `Hauler`, `HaulerPayment` a `trading`;
  salidas, ventas, cobros y compradores a `sales`; cuentas, gastos,
  ingresos, transferencias, presupuesto y planilla interna a `finance`;
  `Loan` a `loans`; `LoanPayment` a los dos (pago con café). Página nueva
  en vivo = `live_updates_from`; modelo nuevo = `include LiveUpdates`.
- `live_refresh_controller.js` (en el `<body>`): con una ventana abierta
  (modal, guía) la actualización espera a que se cierre; conserva los
  toasts y los `<details>` abiertos, y los atributos que un elemento marca
  con `data-live-keep` (el morph devuelve todo a como lo manda el
  servidor: lo que el JavaScript cambia a mano, como el `hidden` del botón
  «Filtrar» de los filtros en vivo, se marca así); las filas nuevas (`tr`/`li`/`.data-card`
  con id) entran con brillo y las cifras (`.stat dd`, `[data-live-value]`)
  que cambian dan un pulso. «En vivo» abajo a la izquierda mientras la
  conexión está abierta.
- Action Cable autentica con la cookie de sesión y rechaza usuarios
  inactivos (`ApplicationCable::Connection`). Adaptador `async`: con más
  de una instancia o más workers de Puma habría que pasar a Solid Cable o
  Redis. En test los specs de pantalla corren los jobs en línea.

**Usuarios conectados** (`Presence`, Fernando, 2026-10-13): toda página con
sesión mantiene **una** suscripción a `PresenceChannel` (`presence.js`,
importado una vez en `application.js`; sobrevive a las visitas de Turbo y se
suelta en una página sin `<meta name="presence">`, como el inicio de sesión
tras salir). Un usuario está conectado mientras tenga alguna pestaña abierta.
En el Inicio van en la fila del saludo, al otro extremo: círculos
pequeños con las iniciales y un punto verde; al pasar el puntero o con el
foco abren **su tarjeta** (`dashboard/_active_user_card`, `.presence-card`:
una tarjeta clara, no un tooltip), que sigue abierta mientras el puntero o
el foco estén dentro, para hacer clic y desplazarse (Fernando, 2026-10-16); más de
`Presence::AVATARS` se juntan en «+N». Al lado, con un **anillo gris** en
vez del punto verde, quienes no están conectados pero tuvieron actividad en
la última hora (`Presence::RECENT_WINDOW`, Fernando 2026-10-14: un celular
bloqueado o una pestaña dormida cortan la conexión, pero la sesión sigue en
uso). La actividad es de la sesión (`Session#last_seen_at`, `seen!`): cada
solicitud la mueve, como mucho una vez por minuto, y cerrar la pestaña
también. Quien cierra sesión sale, porque su sesión se borra. El tooltip
dice «En línea» o «Última actividad: 09:42». Al entrar o salir alguien se
reemplazan por el stream de Turbo `presence` (solo nombres y horas). **El usuario con
id 1 nunca sale como conectado** (`Presence::HIDDEN_USER_IDS`), pero ve a los
demás.
**Y solo él ve, al pasar el puntero, la última actividad y la página en
que está cada uno** (`Presence::WATCHER_IDS`, Fernando 2026-10-15):
`presence.js` avisa por el canal (`visit`) cada página que se abre, la de
un modal o panel lateral y, al cerrarlo, la de abajo; se guarda en la sesión
(`Session#visited!`: ruta y título, `last_path`, `last_page_title`, y
cuenta como actividad). Con varias sesiones sale la más reciente. Su tarjeta trae además, con
enlaces y desplazamiento propio, la página en que está (abre la página
completa), **las páginas recientes** (`PageVisit`, las últimas
`PageVisit::KEEP` por usuario; fuera del respaldo, como las sesiones) y
**lo que hizo** (sus eventos de auditoría; abre el detalle en el modal),
los últimos `Presence::CARD_ITEMS` de cada uno. Solo se guardan rutas
propias de la app (nunca `//otro-sitio`). El panel se reemplaza con
**morph** y cada círculo tiene el mismo id en línea o reciente
(`presence_user_N`): una tarjeta abierta no se cierra ni pierde su
desplazamiento cuando llega una actualización. Su Inicio
escucha `Presence::WATCH_STREAM` en vez de `presence`, y solo su página
recibe ese stream firmado: a los demás no les llega ni la ruta. Vive en la memoria del proceso, como el adaptador `async`.

**¿Cuadra hoy?** (`DailyCheck`, `dashboard/_daily_check`, Fernando,
2026-11-18): tarjeta del Inicio **solo para administradores**, una línea
por cosa que todavía no cuadra hoy, cada una abre donde se arregla: café
(estado y bodega) con existencia sin conteo hoy, cajas sin arqueo hoy (o
la diferencia del arqueo), compras de hoy sin facturar, salidas de hoy sin
lotes, salidas del último mes que pasan una tolerancia sin motivo y
cuentas en negativo. «Todo cuadra» cuando no falta nada.

**Productores que no venden hace…** (`IdleProducers`, Fernando,
2026-11-13): tarjeta del Inicio (frame `idle-producers`, para quien ve
Productores) con una lista de 7 días, 15 días o un mes: los productores
que ya vendieron y cuya última compra activa es de antes, **los últimos
30** (los que dejaron de vender más recientemente primero), con zona,
fecha y días. «Ver todos» abre la lista completa en el modal
(`trading/idle_producers#index`, filtros, orden y carga continua).
Decisión de implementación, **pendiente de confirmar**: los que nunca
vendieron no salen.

**Café en la bolsa** (`CoffeeMarket`, Fernando, 2026-10-13): tarjeta del
Inicio, a todo el ancho (precio, línea y rangos en una fila; apilados en
angosto), con el arábica «C» de ICE Nueva York (`KC=F`, centavos de dólar por
libra): precio, cambio contra la sesión anterior, línea del último mes,
rangos del día y de 52 semanas. Sale del endpoint público de gráficos de
Yahoo Finanzas (gratis, sin clave, **no es una API oficial**: puede cambiar
o fallar). Se pide aparte en un frame perezoso (`coffee_markets#show`), se
guarda 15 min en la caché (un fallo, 2 min) y si no responde dice «no
disponible». Es solo referencia: no toca el precio de las compras. En los
specs nunca sale a internet (`spec/support/outside_services.rb`).

**Mi configuración** (Fernando, 2026-10-13): el nombre del usuario en la
navegación abre su configuración en el modal (`UserSettingsController`,
`UserSettingPolicy`: cada quien la suya). Es un formulario completo: **sus
datos** (foto, nombre y correo), la pantalla (abajo) y **su contraseña**;
cambiar el correo o la contraseña pide la contraseña actual
(`password_challenge` de `has_secure_password`). Nunca cambia permisos,
`admin` ni `active`. Debajo, aparte del formulario, sus **huellas**
(ver «Huella digital»). Las opciones de pantalla:
- **Páginas que se abren encima** (`window_style`): `modal` (ventana al
  centro) o `drawer` (panel que entra desde la derecha; `.modal.drawer`).
  El drawer **mide lo que su página necesita, hasta el 90 % del ancho**
  (Fernando, 2026-10-13): un formulario corto no queda en un panel vacío
  (mínimo 34rem); los párrafos se ajustan al ancho de los campos en vez
  de ensancharlo, y una página con tablas o con `@container` toma el
  90 %. En el drawer, un `modal_link_to` navega **dentro
  del mismo panel** (`ModalSupport#modal_frame_for`), salvo un `?picker=1`,
  que se apila encima para no perder el formulario de abajo.
- **Menú principal** (`nav_position`): `top` o `left` (`layouts/_sidebar`,
  desde `lg`; en el celular sigue arriba). El de la izquierda **se esconde
  a solo íconos** con su botón (`sidebar_controller.js`): al pasar el
  puntero o con el foco, el ícono crece y su nombre sale en un tooltip al
  lado, **sin ensanchar la barra**. Se recuerda en la cookie
  `sidebar_collapsed` (`SidebarState`), no en el usuario: la página llega
  del servidor ya plegada y plegar no escribe nada ni se audita.
- **«Atrás»** (`modal_controller.js`, en el layout `modal`): cada ventana
  recuerda las páginas que mostró (solo las pedidas con GET); «Atrás» vuelve
  a la anterior, o, si no hay, cierra la ventana de arriba y deja la de
  abajo. Guardar un formulario sigue cerrando la ventana y refrescando la
  página.

**Huella digital** (passkeys, WebAuthn, gema `webauthn`; Fernando,
2026-10-13): **una forma más de entrar, la contraseña sigue sirviendo**.
Cada usuario registra la huella (o el desbloqueo) de cada dispositivo en Mi
configuración (`WebauthnCredentialsController`, `WebauthnCredential`: solo
la llave pública, con nombre del dispositivo y último uso); en el inicio de
sesión, «Entrar con huella» deja que el dispositivo elija la llave (sin
escribir el correo: credenciales descubribles con verificación del usuario)
y entra (`PasskeySessionsController`, mismo límite de intentos que el
login, auditado como `sign_in` con `method: passkey`; un usuario inactivo
no entra). `passkey_controller.js` hace las dos ceremonias. La parte
confiable (`Passkeys.relying_party`) es el host de la petición: una huella
solo sirve en el dominio donde se registró (en Render, el de producción) y
WebAuthn exige HTTPS o `localhost`. En los specs: `WebAuthn::FakeClient`
en los de petición y el autenticador virtual de Chrome en el de pantalla
(visitando `localhost`, no una IP).

**Huella de las personas** (lector ZKTeco ZK9500, Fernando, 2026-11-14)
[CONFIRMADO: solo administradores registran y borran, con consentimiento de
la persona; el dedo llena el campo de persona de la página y, según la
página, hace lo relacionado; un «cliente» es un productor o alguien que
compra café; PCs con Windows 11]. Distinto de la «Huella digital» de los
usuarios (passkeys): esta identifica a cualquier persona (productor,
carrero, motorista…).
- **Programa del lector** (`tools/fingerprint_bridge`, C# .NET 8, se compila
  con `dotnet publish`; ver su README): en cada PC con lector, junto al reloj.
  Llama al `libzkfp.dll` que instala el ZKFinger SDK 5.x (ningún archivo del
  SDK va al repositorio, que es público). Carga todas las plantillas en la
  memoria del lector y reconoce cada dedo **1:N en la PC** (el algoritmo del
  SDK solo existe para Windows; el servidor nunca compara huellas). Habla con
  el sistema por HTTPS (`fingerprint_bridge/pairing`, `/templates`) y por
  Action Cable (`FingerprintBridgeChannel`, con `Authorization: Bearer` y
  `Origin`), y se reconecta solo. Registro: 3 lecturas del mismo dedo
  (`DBMatch`), si la primera ya es de otra persona lo dice (`duplicate_fid`)
  y se junta con `DBMerge`.
- **Lectores** (`FingerprintStation`, Administración → Lectores de huella,
  solo administradores): se crean desde el navegador de esa PC, que queda
  **enlazado** (cookie firmada `fingerprint_station_id`; otro navegador, con
  «Usar en este navegador»); el programa se empareja con un código de 6
  números que vence en 15 minutos y recibe una llave; solo se guardan sus
  resúmenes (HMAC). Desactivar corta programa y navegadores. Si el programa y
  el lector están conectados vive en la memoria del proceso (como
  `Presence`) y sale abajo a la izquierda («Lector listo»,
  `#fingerprint-status`).
- **Huellas** (`Fingerprint`): una por dedo y persona, la plantilla (base64)
  **cifrada** con una llave derivada de `secret_key_base` (nunca la imagen),
  fuera de la auditoría (`[FILTERED]`); se registran desde el detalle de la
  persona (`administration/fingerprints`, espera en vivo,
  `fingerprint_enroll_controller.js`; `FingerprintEnrollment` guarda el
  pedido en memoria 3 minutos y crea la huella como el administrador que
  pidió). Se borran con la persona y **pasan a la principal al fusionar**
  (un dedo que tienen las dos se queda el de la principal). Cada cambio avisa
  a los programas que recarguen.
- **Al poner el dedo** (`FingerprintChannel` → `fingerprint.js`): solo viajan
  ids; la página pide `fingerprint_matches/:id` con los permisos de su
  usuario. En la ventana de arriba (o la página): (1) **llena el campo** de
  persona: los buscadores (`record_picker`, del tipo que el usuario puede
  buscar) y el motorista de «Nueva salida» (`data-fingerprint-person-select`);
  (2) si la página tiene su acción (`fingerprint_visit`): Facturar compras →
  sus compras, Productores → el productor, Carreros → el carrero, Estados de
  cuenta → el suyo, Personas → la persona; (3) si no, abre el **panel de la
  persona** (`PersonPanel`) en la ventana o el panel lateral; con otra
  ventana abierta, un aviso con «Abrir su panel»; una huella desconocida,
  «No se reconoce esa huella».
- **Panel** (cualquier usuario: las personas son catálogo compartido; cada
  parte pide su permiso y lo propio): roles, DNI, teléfono, zona, avisos
  (préstamos vencidos, compras sin facturar, datos que faltan), la tarjeta
  de «Nueva compra» (productor) o de «Nuevo préstamo» (quien solo debe), lo
  que se le debe al carrero y las salidas en camino del motorista; **atajos**,
  el primero resaltado: Nueva compra, Facturar sus compras, Registrar abono
  (el préstamo vencido o el que vence primero), Nuevo préstamo, Estado de
  cuenta, Pagar al carrero, Nueva salida con él de motorista
  (`new_sales_shipment_path(driver_id:)`) y ver su ficha.
- Decisiones de implementación, **pendientes de confirmar**: el umbral de
  coincidencia es el del SDK; tras cada dedo el lector espera 1.5 s; el panel
  lo ve cualquier usuario con sesión; registrar pide un navegador enlazado
  al lector.

**Fotos de perfil** (`ProfilePhoto`, `HasPhoto`, Fernando 2026-10-13):
personas (y por ellas productores, clientes, colaboradores) y usuarios.
Se guardan en la base, en su propia tabla (no hay almacenamiento de
archivos en el servidor), solo JPG, PNG o WebP revisados por su contenido,
de hasta 1 MB: el navegador achica la foto a 512 px antes de enviarla
(`photo_input_controller.js`, `shared/_photo_field`, con botón en
español). Se sirven en `/profile_photos/:id?v=` a usuarios con sesión.
`avatar(record)` muestra la foto o las iniciales; para listas,
`includes(:photo_info)`, que no carga los bytes. La foto se audita sin sus
bytes.

**Ubicación en el mapa** (Fernando, 2026-10-13, con OpenStreetMap: gratis
y sin clave): personas y fincas tienen `latitude` y `longitude`
opcionales (`HasAddress`: las dos o ninguna, dentro del globo). El mapa
está en `shared/_address_fields` (`location_map_controller.js`, Leaflet
1.9.4 vendorizado en `vendor/javascript/leaflet.js` y su CSS en
`app/assets/stylesheets/leaflet.css`): tocar el mapa pone el pin
(arrastrable), «Usar mi ubicación» usa la del dispositivo y las
coordenadas se pueden escribir o pegar de Google Maps. Los detalles de
productor, persona y finca muestran el mapa con «Abrir en Google Maps»
(`shared/_location`). Las teselas salen de `config.x.map_tiles_url`
(en test, ninguna: los specs no salen a internet). En el mapa solo va el
crédito obligatorio, «© OpenStreetMap» con enlace a su página de derechos
(licencia ODbL y política de teselas), en 8 px; el de Leaflet no se
muestra (BSD no lo pide).

**Respaldo de datos** (`DataBackup`, Administración → Respaldo, Fernando
2026-10-12; **solo el usuario con id 1**, y mientras sea administrador:
`User::DATA_EXPORTER_ID`, `User#data_exporter?`, Fernando 2026-10-13; a
los demás no les aparece. El CSV de cada reporte sigue para quien ve el
reporte): descarga un `.zip` con una carpeta
`respaldo-AAAA-MM-DD-HHMM/` que trae `base.dump` (pg_dump formato custom,
sin datos de `sessions`), `csv/` con una tabla por archivo (BOM para Excel,
sin `password_digest` ni sesiones) y `LEEME.txt` con cómo restaurar. Si el
servidor no tiene `pg_dump` o es más viejo que la base (PostgreSQL 18), el
respaldo trae solo los CSV y lo explica; la pantalla muestra ambas
versiones antes de descargar. **Verificar en Render** (`pg_dump --version`
en el shell del servicio). Cada descarga se audita (`backup`).

**Centro de control** (Administración → Centro de control,
`administration/control_center`, Fernando 2026-11-15; **solo el usuario con
id 1**, `MaintenancePolicy`), con dos pestañas:

- **Desarrollos cotizados aparte** [CONFIRMADO: «para llevar el control de
  los desarrollos que son cotizados aparte»]. Lo que se le cobra aparte al
  cliente vive en `PaidFeature::CATALOG` (clave, submódulos que abre, horas
  estimadas y utilidad alta / media / baja; textos en `paid_features.catalog`)
  y su estado en `paid_features` (activo, precio acordado, notas, quién y
  cuándo lo activó; auditado). **Valor sugerido = horas × valor por hora**
  (`ControlSetting#hourly_rate`, uno global que solo el usuario 1 cambia;
  Fernando quiere un precio por hora accesible para tener clientes
  agradecidos; empezó en L 100). **Un submódulo de un desarrollo apagado no
  existe para nadie salvo el usuario 1**: `User#can?` dice que no aunque sea
  administrador o tenga el permiso (`PaidFeature.locked?`, leído una vez por
  solicitud en `Current.locked_submodules`), y sale de menús, pestañas y la
  pantalla de permisos (`AppModule.offered_submodules`). Al activarlo, los
  administradores entran y a los demás se les da en Usuarios → Permisos.
  Hoy: **Huella de las personas** (activa, precio acordado L 2,500; no tiene
  pestaña propia, apagarla no la oculta) y **Préstamos de los dueños**
  (apagado hasta que Fernando decida). **Todo desarrollo nuevo que se cotice
  aparte entra a este catálogo**, con sus horas y utilidad. El mismo bloque
  (`administration/control_centers/_features`) sale también al final de
  **Configuración del sitio**, solo para el usuario 1 (Fernando,
  2026-11-15: «ponlo en configuración del sitio»).
- **Mantenimiento de datos** (abajo).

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

**Encuesta de conformidad** (`SatisfactionResponse` +
`SatisfactionResponseItem`, Fernando, 2026-11-29): desde el
**2026-12-07** (`SatisfactionResponse::STARTS_ON`) les sale sola a los
**administradores** (nunca al usuario 1), en la ventana, al abrir una lista
o un detalle (nunca sobre un formulario; `satisfaction_survey_src` en el
layout): si están satisfechos, si lo sienten completo y, si no, **lo que
falta, cada cosa por separado** (tipo: funcionalidad, validación,
herramienta, reporte u otro; módulo; urgencia; descripción de al menos 15
letras) y comentarios. Dice que al estar de acuerdo se puede crear y firmar
el contrato de finalización y empezar los 3 meses de soporte gratis, y
**nunca menciona fechas ni plazos**. «Responder después» (o cerrarla) la
deja hasta el día siguiente para ese usuario (`User#survey_postponed_on`);
**cuando alguien la envía, no sale a nadie más**. En el Centro de control,
pestaña «Encuesta de conformidad» (solo el usuario 1): «Ver la encuesta
(prueba)» la abre como la ven los administradores sin guardar nada, y abajo
las respuestas y quién la pospuso.

**Cierres diarios** (Compra de café, Comercialización y Préstamos;
Fernando, 2026-11-23): flechas al día anterior y siguiente junto a la fecha
(`shared/_day_picker`, nunca después de hoy); **«Confirmar cierre»**
(`DailyCloseConfirmation`, uno por módulo y día, quién y cuándo, **sin
candado**; lo confirma quien ve ese cierre y solo un administrador lo
quita); y en los de Compra de café y Comercialización, **«Combustible del
día»** (`shared/_fuel_day`): los despachos de combustible de la empresa a
los vehículos ese día, «Registrar despacho» y **«Cerrar combustible del
día»** (`FuelDayClose`, **uno por día para todo el negocio**: hecho en un
cierre sale hecho en el otro y no se hace dos veces; un administrador lo
reabre).

**Cuadrar** (Fernando, 2026-11-23: «facilitar lo de inventario y cuentas
para que puedan cuadrar fácilmente»): **«Cuadrar inventario»**
(`sales/stock_squares`, `StockSquare`, desde Inventario) pone cada estado
de cada bodega activa en una página con lo que dice el sistema y lo
contado, y guarda un conteo por fila escrita; **«Cuadrar cuentas»**
(`finance/account_squares`, `AccountSquare`, desde Cuentas) hace lo mismo
con un arqueo por cuenta activa, al día elegido. Todo o nada; lo vacío no
se cuenta. **Movimientos no lista los ajustes por arqueo**
(`MovementFilter::SOURCES`); siguen en saldos y estados de cuenta.

**Inicio** (`Dashboard`, `dashboard/show`), **sin huecos** (Fernando,
2026-10-12): cifras y módulos llenan cada fila (`flex-wrap` con
`flex-1`), y en pantallas anchas «Actividad reciente» va a la derecha con
la misma altura que la columna izquierda (pendientes + módulos) y se
desplaza por dentro (`contain: size`). Es un centro de operaciones con
saludo, propósito, fecha y temporada; acciones frecuentes (solo las que el
usuario puede hacer en módulos que puede ver); resumen de operaciones
(compras de hoy, QQ de la temporada, préstamos por cobrar, fincas activas y
pendientes); tareas pendientes, solo si existen (compras sin facturar,
facturas sin cancelar, préstamos vencidos, períodos por pagar, empleados
de planillas por día sin salario; y desde el 2026-10-25 **carreros por
pagar**, **conversiones abiertas** y **estados del café en negativo** en
el inventario; desde el 2026-10-26, **uva sin procesar**); **lo que debes y lo que te deben** (Fernando, 2026-10-25,
`Dashboard#owed_by_business` / `#owed_to_business`: facturas por pagar,
comisiones de carreros, planillas de fincas e interna por pagar y
anticipos de compradores contra ventas y préstamos por cobrar, con caja y
bancos al lado; solo sumas de lo que cada módulo ya guarda, de los módulos
que el usuario ve, cada línea abre su lugar); actividad reciente de los módulos que
ve, con enlace; café en la bolsa y usuarios conectados; y sus módulos. La cifra
«Pendientes» (y «Ver el detalle» del panel) abre en el modal **Tareas
pendientes** (`PendingWorkController`): **cada tipo uno debajo del
otro** (Fernando, 2026-11-13; antes, una pestaña por tipo) con cuántos hay
(nunca enlaces `#ancla`, que dentro de un frame cargaban el Inicio), cada
uno con sus registros, lo más viejo primero, y el botón que lo resuelve (Facturar por productor,
Registrar abono, Pagar el período, Asignar salario), solo si el usuario
puede hacerlo. Los formularios se abren encima; «Atrás» vuelve a la lista. Todo sale de los datos y scopes existentes;
nada se estima ni se inventa.

Cada módulo tiene su namespace de controladores. Implementar una funcionalidad
es llenar su carpeta, no crearla.

### Documentos privados (Administración, Fernando, 2026-10-22)

- **Dos documentos fijos**: el pagaré y el contrato privado de préstamo
  (`PrivateDocument::KEYS`). No se agregan ni se borran: `PrivateDocument.
  ensure_all!` crea las dos filas vacías si faltan (en GET, sin auditoría).
  Ver y editar: **solo administradores** (`PrivateDocumentPolicy`).
- **El texto es del cliente y nunca va al repositorio** (es público): vive
  en la base. Las plantillas convertidas de sus Word, con sus variables,
  están en `docs/2026-10-22/documentos_privados/` (local) y se cargan con
  `bin/rails "private_documents:load[promissory_note|loan_contract,archivo.html]"`.
  Para producción: copiar el HTML en la vista «Código fuente» del editor.
- **Editor**: Jodit 4.17.1 (MIT), build «fat» vendorizado
  (`vendor/javascript/jodit.js`, pin sin precarga; su CSS en
  `vendor/stylesheets/jodit.css`, que no entra en `:app`), cargado solo
  en el formulario (`document_editor_controller.js`): negrita, alineación,
  tamaños, listas, tablas, pegar desde Word y vista HTML (área de texto,
  nada de otros sitios). Sin imágenes, archivos ni enlaces.
- **Variables**: `<span data-variable="grupo.nombre">` (`PrivateDocumentVariables`:
  persona, préstamo, fecha de impresión, negocio), puestas desde el panel
  derecho; en el editor son una sola pieza. Al guardar, `PrivateDocumentHtml`
  limpia el HTML (solo formato; variables desconocidas se quitan). Montos y
  tasas en letras con `NumberWords`. Un dato vacío se imprime como línea en
  blanco.
- **Imprimir, por préstamo** (Fernando, 2026-10-23; pide crear en
  `loans`, `PrivateDocumentPrintPolicy`): cada préstamo (fila o tarjeta
  del estado de cuenta y su detalle) lleva «Pagaré» y «Contrato»
  (`loans/loans/_print_buttons`; la tabla con `document_prints:`,
  `LoanDocumentPrints`). Abren la **vista previa** (`document_prints#new`,
  página completa, nada se guarda): el documento lleno con la persona y
  ese préstamo, el aviso de lo que saldrá en blanco y «Completar datos de
  la persona» (su formulario en el modal, si puede editar personas; al
  guardar la página se vuelve a llenar) o «del negocio» (admins).
  «Imprimir» guarda la impresión tal como salió (`PrivateDocumentPrint#body`,
  fuera de la auditoría) y la abre con la ventana de impresión
  (`print_controller.js`, `auto`). No hay impresión sin préstamo ni
  botones globales en el estado de cuenta.
- **Contador por préstamo y documento** junto a cada botón, para todos los
  que ven el préstamo; al pasar el puntero, **solo administradores** ven
  las últimas `PrivateDocumentPrint::HISTORY_SIZE` (fecha y usuario; abren
  el impreso), en una tarjeta fija en pantalla (`print_count_controller.js`)
  que la tabla no corta. Papel carta, con el membrete. **En papel** (un
  estado de cuenta, la lista impresa) no salen el botón ni el contador:
  solo «✓ Se le otorgó el pagaré» / «… el contrato» si ya se imprimió
  (Fernando, 2026-11-29); si no, nada.
- El estado de cuenta de un productor lleva «Ver productor» (su página en
  Compra de café), para quien ve ese módulo.

### Comercialización (`sales`, Fernando, 2026-10-23)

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
  de procesamiento**. Combustible, personal y mantenimiento del vehículo
  fuera de un proceso esperan la pregunta 23.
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
  del Inicio («Uva sin procesar»), con «Procesar».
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
  `secondary_phone`, opcionales). Pendiente de
  preguntar: si el precio del viaje se paga desde una cuenta (hoy solo se
  anota, no mueve dinero); sí suma al costo de la salida (Fernando,
  2026-11-12). Lo que las salidas tenían escrito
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
  lotes de la salida). Valor y comisión salen de las netas que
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
  nadie** (Fernando, 2026-11-18; del 2026-11-12 al 18 un administrador la
  editaba, la anulaba con cobros y editaba cualquier cobro): para
  corregirla se quitan sus cobros, del último al primero, se anula y se
  registra de nuevo. Un cobro solo cambia de cuenta (Consolidación;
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
  Después se **aplica a una o varias ventas por un % del anticipo**, como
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
  devoluciones y su recibo.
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
  - Solo cuentan los préstamos desde el día en que empezó el inventario
    (`SiteSetting#supply_stock_starts_on`, `SupplyStock.starts_on`); los
    de antes quedaron entregados con su préstamo (migración) y uno nuevo
    con fecha anterior nace entregado. Nada se guarda: `SupplyStock` lo
    calcula.
- **Contratos con exportador** (aplicar libras a contratos en orden):
  **no se construyen**, siguen abiertos.

### Control financiero (`finance`, Fernando, 2026-10-23)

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
- **La ganancia no se calcula**: cómo la calcula el dueño sigue abierto
  (pregunta 34).

### Compra de café (`trading`)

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
  contando todo. Qué se hace con la retención sigue abierto.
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
  retención de fin de temporada no es un paso todavía (punto abierto).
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

### Préstamos (`loans`) — fase 1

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

### Fincas (`farms`) — fase 1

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
  (`PayrollCalculation`) por empleado; al pagar se puede **abonar a
  préstamos** desde el salario, monto manual por préstamo, nunca más de lo
  que gana (abono normal con forma "Descuento de planilla"; requiere crear
  en `loans`). Un período pagado queda cerrado (asistencia, latas y tareas).
  Solo se quita el pago del último período, con sus abonos.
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

### Reportería (`reports`)

Pedido por Fernando el 2026-10-11: reportes globales (no de un módulo) con
gráficos, filtros útiles para el dueño, carga continua, reportes sugeridos y
filtros guardados por usuario. Los reportes solo **resumen datos que el
sistema ya guarda**; no agregan reglas de negocio.

- **Una pantalla** (`reports/reports#show`, `/reports/:key`): arriba se elige
  el reporte, un reporte sugerido o uno de «Mis filtros»; después vienen los
  filtros, las cifras, los gráficos (plegables, abiertos por defecto) y la
  tabla.
- **Un reporte = una clase en `app/reports/`** que hereda de `Report` y
  declara `filter`, `column`, `measure`, `group`, `kpi` y `detail`, y
  define `scope`, `apply_filters` y `charts` con los constructores de la
  base (`over_time`, `over_time_by`, `breakdown`, `pareto`, `age_buckets`,
  `weekday_hours`). Reporte nuevo = su clase + su lugar en `Report.catalog` +
  su parcial de filtros (`reports/reports/filters/_<key>`) + sus textos en
  `reports.types.<key>`.
- Todo se calcula **en la base de datos sobre todos los registros
  filtrados**, no sobre las filas cargadas. Las fechas con hora (compras) se
  agrupan en hora de Tegucigalpa.
- **Período** (`ReportPeriod`): hoy, ayer, esta semana, semana pasada, este
  mes, mes pasado, últimos 30 o 90 días, esta temporada, temporada pasada,
  las últimas 5 temporadas, este año, año pasado, todo o personalizado. Los
  períodos llegan hasta hoy, y **las cifras se comparan con el mismo tramo
  del período anterior** (este mes hasta hoy contra el mes pasado hasta el
  mismo día). Un filtro guardado guarda la clave del período, no las fechas:
  «Este mes» siempre es el mes en curso.
- **Agrupar por** (día, semana, mes, productor, zona, estado, finca…)
  convierte la tabla en sumas por grupo. Los encabezados ordenan.
- **Todo dentro del frame `report`** (`reports/reports#show`): elegir
  reporte, sugerido o «Mis filtros» (`navigate_select_controller.js` con
  `frame`), filtros, orden y agrupar navegan solo ese frame. El título de
  la pestaña lo pone `document_title_controller.js`. La página lleva
  `turbo-cache-control: no-cache` para que atrás/adelante pidan la consulta
  al servidor. Los gráficos van en un contenedor permanente cuyo id depende
  de los filtros sin el orden: ordenar no los recarga.
- **Tabla con carga continua**: 50 filas por página; la siguiente llega como
  turbo stream cuando el botón «Cargar más» se acerca a la pantalla
  (`infinite_scroll_controller.js`). Los gráficos cargan aparte, en su
  propio frame (`reports/reports#charts`), para que la tabla no los espere.
- **Gráficos** (`report_chart_controller.js`): barras, apiladas,
  horizontales, líneas, combinados con segundo eje, Pareto, dona,
  dispersión y mapa de calor (HTML). Bajo cada uno, «Ver los datos» muestra
  sus números.
- **Mapa** (Fernando, 2026-10-13; `Report#locations`, `reports/reports/_map`,
  `report_map_controller.js` con Leaflet): un círculo por persona o finca
  con ubicación (`Report::PLACES`), su área según la cifra del reporte, con
  su nombre y cifra al pasar y «Abrir» su página; abajo, cuántos no salen
  por no tener ubicación. Lo traen compras (la finca de la compra, o el
  productor si la finca no tiene punto), productores, facturas, préstamos
  (abre el estado de cuenta), personas, planillas, latas y gastos (abren la
  finca). Solo dibuja datos guardados; no estima ubicaciones. La demo trae
  puntos ficticios alrededor de Morocelí.
- **Permisos**: un reporte pide ver Reportería **y** ver la pestaña de donde
  salen sus datos (`ReportPolicy`, `Report.permission_keys`: el de compras,
  Compras; el de facturas, Facturas). Personas pide Compras, Estados de
  cuenta y Planillas; Entradas y salidas, los tres módulos y muestra solo
  las fuentes de las pestañas que el usuario ve; Gastos, Gastos o
  Inversiones, y solo los tipos que ve. Guardar filtros solo
  pide ver Reportería: son de cada usuario y nadie más los ve.
- **Reportes sugeridos** (`ReportPreset`): preguntas frecuentes ya filtradas
  (compras sin facturar, facturas pendientes, préstamos vencidos,
  productores que dejaron de vender…).
- **Exportar**: CSV con todas las filas filtradas (hasta 50,000), con BOM
  para que Excel lea los acentos.
- **Entradas y salidas de dinero**: salen los abonos a facturas (cada uno
  en su fecha), los pagos a carreros, préstamos en efectivo (los insumos no son dinero),
  planillas (lo entregado) y gastos; entran los abonos en efectivo,
  transferencia o cheque (con café o por planilla no se mueve dinero). Las
  ventas de café todavía no existen en el sistema.
- **Cuadre por salida y merma por semana** (Fernando, 2026-11-18): el
  reporte de salidas trae lo que dicen las compras de sus lotes (brutas y
  netas, `LOTS_GROSS`/`LOTS_NET`), la merma neta y su % por salida, la
  merma (%) como cifra y medida, y dos sugeridos: «Cuadre por salida» y
  «Merma por semana» (agrupado por semana).
- `config/brakeman.ignore` marca como falsos positivos el SQL de la base de
  reportes: el orden y las columnas salen de lo que el reporte declara en
  código, nunca de un parámetro.

## Puntos abiertos

| Punto | Qué bloquea | Quién decide |
| --- | --- | --- |
| Tabla de precios (zona + calidad + bolsa) y categorías de calidad | Precio automático; hoy es manual | Cliente |
| Retención de fin de temporada (ya decidido: es la suma de los QQ de temporada del productor, sin café corriente) | Qué se hace con ella y su reporte | Cliente |
| Reportes por temporada (qué muestran) | El reporte de temporada que pida el cliente; los reportes generales ya filtran por temporada | Cliente |
| Planillas: séptimo día, décimo, IHSS u otras deducciones o bonos | Cálculo legal de planillas | Cliente |
| Si la factura siempre agrupa hasta 4 compras | Hoy no hay límite | Cliente |
| Cómo calcula el dueño la ganancia | Reporte de ganancias | Cliente |
| Combustible, personal y mantenimiento del vehículo en el valor del café: ¿por lote o repartidos por libra? (pregunta 23) | Sumarlos a los costos acumulados del inventario | Cliente |
| Decisiones de implementación de inventario por lotes y bodegas (2026-10-26): libras netas, reparto en proporción, lotes recalculados, cuándo se desactiva una bodega; un lugar de procesamiento puede hacer los dos procesos; gastos de procesamiento: forma de cobrar del último gasto del lugar, procesos con gastos no se anulan | Ajustes a lotes, bodegas y gastos | Fernando / Cliente |
| Calidad por bodega | Depende de las categorías de calidad | Cliente |
| Decisiones de implementación de las pantallas de cobro (2026-11-03): tramos de la cartera (30/60/90 días), «vencen pronto» a 7 días, semanas del calendario de lunes a domingo y 12 hacia adelante | Ajustes a Cartera, Calendario y el Inicio | Fernando |
| Decisiones nuevas, por confirmar (2026-10-25): la liquidación del comprador pasa a ser lo que se cobra de la venta; los avisos de «Nueva compra» salen cuando la humedad, el rendimiento o el precio se alejan más de 30 % de lo normal (`PurchaseDefaults::UNUSUAL_PERCENT`) | Ajustes a la venta y a los avisos de la compra | Fernando / Cliente |
| Precio del viaje del transportista: ¿se paga desde una cuenta (movimiento de dinero)? (Ya suma al costo de la salida, Fernando 2026-11-12) | Pago al transportista | Cliente |
| Huella de personas (2026-11-14): umbral de coincidencia del SDK, 1.5 s entre dedos, el panel lo ve cualquier usuario con sesión, registrar pide un navegador enlazado; firma con huella en recibos, asistencia por huella y huella para entregar préstamos son ideas sin confirmar | Ajustes al lector y al panel | Fernando |
| Decisiones de implementación, por confirmar (2026-11-13): lotes (factura solo si todas sus compras están en la bodega del lote; anular la factura la saca de sus lotes; lo que falta de una compra sale de lo más viejo); «productores que no venden» deja fuera a los que nunca vendieron; un préstamo con fecha antes del inventario de insumos nace entregado; una fecha de entrega de insumos es la del día en que se marca | Ajustes a lotes, Inicio e insumos | Fernando |
| Contratos: moneda, cobro, aplicar libras a contratos | Ventas / contratos | Cliente |
| Reporte exacto que piden el contador y el SAR | Reportería | Cliente |
| `pg_dump` en Render (versión ≥ 18) | Que el respaldo incluya `base.dump` en producción | Fernando + Render |
| Numeración inicial de facturas (el Excel va por ~2,800) | Hoy empieza en 0001 | Cliente |
| Documentos privados: «Pagaré No.», representante del negocio, lugar de pago, finca, forma de entrega, precio y calidad del café y garantía | Se quedan como línea en blanco para llenar a mano | Cliente |
| Logo y colores (dijeron que tienen) | Pulido visual | Cliente |
| Servicio de correo | Recuperación de contraseña por correo | Fernando |
| Transferencia del workspace de Render al cliente | Pasar a Render de pago (etapa 3) | Fernando + Render |
| Si el despliegue espera a que pasen los tests | Configurar el despliegue (etapa 2) | Fernando |
| Paleta de colores y tipografía | Pulido visual antes de la demo | Fernando |
| Qué pasa si el cliente rechaza el estilo en la demo | — | Fernando |

Resueltos: confirmadas por Fernando el 2026-10-25 las decisiones de
implementación de pago con café, abonos a factura, pagos a carreros, horas
y días extra, Control financiero (cuenta opcional en los otros módulos y
obligatoria en gastos e ingresos; presupuesto sin gastos de planilla; otros
ingresos y transferencias se quitan y se registran de nuevo),
Comercialización (un estado por salida y por venta; salir de más avisa;
tolerancia en ambos sentidos; cobros en orden, sin pasar del saldo, quitando
solo el último; la venta no se edita, para nadie desde el 2026-11-18),
conversiones, anticipos y planilla
interna; **no hay recargo por mora**. Versión de Ruby (3.4.x), Ubuntu 24.04 LTS, ambiente WSL, regla del
último administrador activo (se bloquea), idioma del código (inglés), campos de
`Person`, personas/clientes/colaboradores en `administration`, formato,
unicidad y obligatoriedad de DNI (13 dígitos) y RTN (14 dígitos): ninguno es
obligatorio. Préstamos fase 1: tasa mensual por préstamo, interés simple
por día sobre saldo, abono a interés y luego capital, score por puntualidad
(Fernando, 2026-09-28). Fincas fase 1: tipos de planilla, roles y salario propio, asistencia por
día, quincena 1–15 / 16–fin de mes, obra en partes iguales, latas por día,
descuento manual a préstamos, gastos con categoría (Fernando, 2026-10-10).
Cálculo por estado del café (uva con rendimiento,
pergamino con humedad 51 %/12 % y daño), QQ = neto ÷ 125, temporada desde el
1 de septiembre y anulación de compras (Fernando, 2026-10-10).

## Etapas del proyecto

1. **Desarrollo** hasta una demo principal **súper básica**. La prioridad es
   avanzar funcionalidad, no infraestructura.
2. **Tras la demo**: montar la app en Render **gratuito**.
3. **App completa, para entregar**: Render **de pago**, a costo del cliente.
