# Reportería (`reports`)

Reglas generales (permisos, formularios, listas, «todo debe cuadrar») en el CLAUDE.md raíz y en `app/policies`, `app/views`, `app/models`. Los modelos de este módulo están en `app/models/` (carpeta plana).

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
