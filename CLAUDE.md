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
| Ruby | 3.4.x — ver `.ruby-version` (Render lo lee; 3.4.13 desde el 2026-12-01, aviso de seguridad) |
| Base de datos | PostgreSQL 18, igual en local y en Render |
| Frontend | Hotwire + vistas ERB |
| CSS | Tailwind (`tailwindcss-rails`, binario standalone, sin Node) |
| Autorización | Pundit |
| Autenticación | Generador nativo de Rails 8. **No Devise.** |
| Tests | RSpec (`rspec-rails`), `factory_bot_rails`, `pundit-matchers`; system specs con Capybara + Cuprite (Chrome sin ventana); `bullet` (consultas por fila) |
| Tareas en segundo plano | Sin Solid Queue/Cache/Cable. Las actualizaciones en vivo usan Action Cable con el adaptador `async` (en el mismo proceso: una instancia, un proceso de Puma) |
| Asistente de IA | API de Claude con la gema oficial `anthropic` (Haiku 5.5; Sonnet 5.5 opcional); clave en `ANTHROPIC_API_KEY` |
| Gráficos | Chart.js 4.4.7, build UMD oficial en `vendor/javascript/chart.umd.min.js` (importmap, sin Node) |
| Hosting | Render, plan de pago |
| Repositorio | `github.com/LagosTech2000/compraventacafe` |

## Dónde están las reglas

Este archivo tiene solo lo general. Cada carpeta tiene su `CLAUDE.md` con
las reglas de lo que vive en ella; Claude Code lo carga solo al leer un
archivo de esa carpeta. **Los modelos están todos en `app/models/`**: antes
de tocar algo de un módulo, lee el `CLAUDE.md` de ese módulo aunque no
vayas a tocar sus controladores.

| Tema | Archivo |
| --- | --- |
| Glosario español ↔ inglés (léelo antes de nombrar algo) | `config/locales/CLAUDE.md` |
| Permisos por submódulo, lo propio (`OwnedRecord`), reglas de usuarios | `app/policies/CLAUDE.md` |
| Entidades núcleo (`Person` y sus roles), auditoría, «todo debe cuadrar», cierre del día con candado | `app/models/CLAUDE.md` |
| Formularios, direcciones, listas, filtros, orden, modales, guías de ayuda, interfaz, estilos, impresión | `app/views/CLAUDE.md` |
| Errores en español, Inicio, Mi configuración, huella digital (passkeys), fotos, mapa, encuesta, cierres diarios, cuadrar | `app/controllers/CLAUDE.md` |
| Actualizaciones en vivo y usuarios conectados | `app/channels/CLAUDE.md` |
| Seguridad, límites, caché, CI | `config/CLAUDE.md` |
| Specs | `spec/CLAUDE.md` |
| Administración: personas, fincas, zonas, fusionar, respaldo, centro de control, documentos privados | `app/controllers/administration/CLAUDE.md` |
| Mantenimiento de datos | `app/models/maintenance/CLAUDE.md` |
| Huella de las personas (lector ZK9500) | `app/controllers/fingerprint_bridge/CLAUDE.md` |
| Comercialización (`sales`) | `app/controllers/sales/CLAUDE.md` |
| Control financiero (`finance`) | `app/controllers/finance/CLAUDE.md` |
| Compra de café (`trading`) | `app/controllers/trading/CLAUDE.md` |
| Préstamos (`loans`) | `app/controllers/loans/CLAUDE.md` |
| Fincas (`farms`) | `app/controllers/farms/CLAUDE.md` |
| Reportería (`reports`) | `app/reports/CLAUDE.md` |

Una regla nueva va en el `CLAUDE.md` de la carpeta donde vive su código; si
cruza módulos, en el de `app/models`, `app/views` o `app/controllers`. Aquí
solo lo que vale para todo el proyecto.

## Módulos

| Clave | Estado |
| --- | --- |
| `administration` | Usuarios y permisos por pestaña de cada módulo, auditoría, configuración del sitio y documentos privados (solo administradores); respaldo de datos (solo el usuario con id 1); personas, clientes y colaboradores, con su ficha de productor; fincas y zonas (cada una con su permiso); fusionar personas (solo administradores) |
| `sales` | Comercialización: salidas de vehículos con báscula local y del comprador, ventas por libra o por quintal (120 lb por defecto, ajustable por venta) con cobros por abonos, compradores, inventario por estado del café con kárdex y cierre diario |
| `finance` | Control financiero: cuentas (caja y bancos) con saldo y estado de cuenta, ingresos, gastos e inversiones con categoría de dos niveles y comprobante, otros ingresos, transferencias, presupuesto mensual, la planilla interna del negocio (roles, anticipos, horas extra, metas y bonos), la utilidad con interruptores (solo administradores) y el libro único de movimientos de todos los módulos |
| `trading` | Demo: zonas, productores (con pestañas y QQ por temporada), carreros con su comisión y pagos con recibo, compras con cálculo por estado del café y anulación, facturas imprimibles (original y copia) con estado de pago, cierre diario |
| `farms` | Fincas, planillas por día, por obra y de corte por lata, con roles y salarios, asistencia o latas por día, pagos por período (semanal, quincenal, mensual) con descuento a préstamos, planilla de pago imprimible y gastos por planilla |
| `loans` | Préstamos en efectivo, insumos o mixtos a cualquier persona con interés simple, catálogo de insumos, abonos (también con café desde una compra o descontados en planilla) con recibo imprimible, estados de cuenta con historial crediticio y score de pago; cobrar con café, calendario de cobro, cartera por tramo y zona, préstamos por cosecha, cierre diario y simulador |
| `reports` | Una pantalla para todos los reportes del sistema (compras, facturas, productores, préstamos, abonos, insumos, planillas, pagos por empleado, latas, gastos, rendimiento de fincas, personas y entradas/salidas de dinero) con filtros, cifras comparadas, gráficos, tabla con carga continua, reportes sugeridos, filtros guardados por usuario y exportación CSV |

Cada módulo tiene su namespace de controladores. Implementar una funcionalidad
es llenar su carpeta, no crearla.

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

El primer administrador se crea con `db:seed` leyendo `ADMIN_NAME`,
`ADMIN_EMAIL` y `ADMIN_PASSWORD` del entorno. Nunca se escriben credenciales en el repo.

## Puntos abiertos

| Punto | Qué bloquea | Quién decide |
| --- | --- | --- |
| Compra de la retención por los dueños (2026-12-21: a veces la compran: precio de ellos, pago en efectivo, la pasan a su nombre en el IHCAFE y el banco les paga; el comprobante para el productor ya está, 2026-12-24. Falta: ¿es una compra del sistema o un registro aparte?, ¿sale de los QQ del productor y suma a los de los dueños?, ¿el pago del banco entra a una cuenta?) | Compra de la retención | Cliente |
| Reportes por temporada (qué muestran) | El reporte de temporada que pida el cliente; los reportes generales ya filtran por temporada | Cliente |
| Si la factura siempre agrupa hasta 4 compras | Hoy no hay límite | Cliente |
| Decisiones de implementación de Utilidad (2026-12-24, ver `finance/CLAUDE.md`): el café por fecha de compra y venta y lo demás por dinero movido; café sin vender por su cambio de valor, con el que va en camino; el atajo «Sin préstamos» apaga también el capital de los préstamos de los dueños | Ajustes a Utilidad | Fernando / Cliente |
| Varios procesos juntos: «120 libras cada saco» (2026-12-18): ¿calcula los sacos (lb ÷ 120) o solo los reparte? | Ajustes a procesos | Cliente |
| Proveedores de crédito: ¿el interés cambia por insumo o solo por proveedor? (2026-12-18) | Interés por insumo | Cliente |
| Decisiones de implementación de inventario por lotes y bodegas (2026-10-26): libras netas, reparto en proporción, lotes recalculados, cuándo se desactiva una bodega; un lugar de procesamiento puede hacer los dos procesos; gastos de procesamiento: forma de cobrar del último gasto del lugar, procesos con gastos no se anulan | Ajustes a lotes, bodegas y gastos | Fernando / Cliente |
| Decisiones de implementación de las pantallas de cobro (2026-11-03): tramos de la cartera (30/60/90 días), «vencen pronto» a 7 días, semanas del calendario de lunes a domingo y 12 hacia adelante | Ajustes a Cartera, Calendario y el Inicio | Fernando |
| Decisiones nuevas, por confirmar (2026-10-25): la liquidación del comprador pasa a ser lo que se cobra de la venta; los avisos de «Nueva compra» salen cuando la humedad, el rendimiento o el precio se alejan más de 30 % de lo normal (`PurchaseDefaults::UNUSUAL_PERCENT`) | Ajustes a la venta y a los avisos de la compra | Fernando / Cliente |
| Huella de personas (2026-11-14): umbral de coincidencia del SDK, 1.5 s entre dedos, el panel lo ve cualquier usuario con sesión, registrar pide un navegador enlazado; firma con huella en recibos, asistencia por huella y huella para entregar préstamos son ideas sin confirmar | Ajustes al lector y al panel | Fernando |
| Decisiones de implementación, por confirmar (2026-11-13): lotes (factura solo si todas sus compras están en la bodega del lote; anular la factura la saca de sus lotes; lo que falta de una compra sale de lo más viejo); «productores que no venden» deja fuera a los que nunca vendieron; un préstamo con fecha antes del inventario de insumos nace entregado; una fecha de entrega de insumos es la del día en que se marca | Ajustes a lotes, Inicio e insumos | Fernando |
| Contratos: moneda, cobro, aplicar libras a contratos | Ventas / contratos | Cliente |
| `pg_dump` en Render (versión ≥ 18) | Que el respaldo incluya `base.dump` en producción | Fernando + Render |
| Numeración inicial de facturas (el Excel va por ~2,800) | Hoy empieza en 0001 | Cliente |
| Logo y colores (dijeron que tienen) | Pulido visual | Cliente |
| Servicio de correo | Recuperación de contraseña por correo | Fernando |
| Transferencia del workspace de Render al cliente | Pasar a Render de pago (etapa 3) | Fernando + Render |
| Paleta de colores y tipografía | Pulido visual antes de la demo | Fernando |
| Qué pasa si el cliente rechaza el estilo en la demo | — | Fernando |

Resuelto por Fernando el 2026-12-21: en la salida vendida en partes, el regreso a bodega se pesa con tara local, su lote vale en proporción a su neto y un gasto de una sola parte no va a la parte 1; en varios procesos juntos, los sacos se reparten por residuos mayores con al menos 1 por proceso; el combustible despachado se reparte entre las salidas del día por libras (desde ese día); personal y mantenimiento del vehículo se siguen asignando a mano a la salida («Asignar gastos»). Resueltos con la clienta el 2026-12-21: sin calidades de café (el precio sigue manual), sin séptimo, décimo ni IHSS en planillas, sin reporte para el contador o el SAR, pagarés ya completos, el viaje del transportista se paga desde Caja Principal y la confirmación antes de mover dinero en todas las pantallas de dinero salvo el anticipo de la planilla interna. Confirmadas por Fernando el 2026-10-25 las decisiones de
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
Insumos al crédito: interés anual = días ÷ 360 e interés «una sola vez» desde el día de la entrada (Fernando, 2026-12-17). Cálculo por estado del café (uva con rendimiento,
pergamino con humedad 51 %/12 % y daño), QQ = neto ÷ 125, temporada desde el
1 de septiembre y anulación de compras (Fernando, 2026-10-10).

## Etapas del proyecto

1. **Desarrollo** hasta una demo principal **súper básica**. La prioridad es
   avanzar funcionalidad, no infraestructura.
2. **Tras la demo**: montar la app en Render **gratuito**.
3. **App completa, para entregar**: Render **de pago**, a costo del cliente.
