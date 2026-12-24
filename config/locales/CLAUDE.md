# Glosario español ↔ inglés

Cómo se llama en el código cada cosa del negocio. Léelo antes de nombrar algo nuevo (clase, tabla, columna, ruta) y antes de buscar dónde vive algo. El español solo vive en `es.yml`.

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
| Comprobante de retención / licencia de operación (por temporada) | `RetentionReceipt` / `SiteSetting#operating_licenses` |
| Cierre diario | `DailyClose` |
| Cierre del día (todo el negocio, con candado) / día cerrado | `BusinessDayClose` (`administration/day_closes`) / `DayLock` (`locks_day`) |
| Préstamo / abono | `Loan` / `LoanPayment` |
| Insumo / insumo del préstamo / entrada de insumos (con sus líneas) / inventario de insumos | `Supply` / `LoanSupply` / `SupplyEntry` + `SupplyEntryLine` / `SupplyStock` |
| Entrada de insumos al crédito / pago al proveedor / lo que se debe | `SupplyEntry#on_credit` (`credit_interest`: `none` / `monthly` / `annual` / `once`, `interest_rate`) / `SupplyCreditPayment` / `SupplyCreditBalance` |
| Insumo entregado / por entregar (del préstamo) | `LoanSupply#delivered_on`, `delivered_by` (`sales/supply_deliveries`) |
| Salida de insumos (venta por aparte / uso del negocio) y sus líneas | `SupplyExit` (`kind`: `sale` / `business_use`, `sales/supply_exits`) + `SupplyExitLine`; en el libro, `supply_sales` |
| Insumo de la empresa (combustible, aceite: no se presta) / despacho a un vehículo / pantalla «Combustible» | `Supply#business_use` / `SupplyExit` «Uso del negocio» con `vehicle_id` (y `purchase_id` opcional; `SupplyExit.dispatches`; formulario «Despachar combustible»: `sales/fuel_dispatches#new`) / `sales/fuel_dispatches#show` (`FuelDispatchFilter`) |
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
| Asistente de IA / conversación / mensaje / uso (costo) / reporte al desarrollador / tope mensual | `Assistant` (`app/services/assistant`) / `AssistantConversation` / `AssistantMessage` / `AssistantUsage` / `AssistantReport` / `Assistant::MONTHLY_CAP` |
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
| Resultado de varios procesos juntos / grupo / costo del proceso | `ConversionGroupResult` (`sales/conversion_group_results`) / `CoffeeConversion#result_group` / `CoffeeConversion#cost` (`Cost`) |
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
