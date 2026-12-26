# Controladores: errores y pantallas fuera de los módulos

Errores en español, Inicio, Mi configuración, huella digital, fotos, mapa, encuesta, cierres diarios y cuadrar. Cada módulo tiene su carpeta con su propio CLAUDE.md (`sales/`, `finance/`, `trading/`, `loans/`, `farms/`, `administration/`); Reportería en `app/reports/CLAUDE.md`.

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

**Asistente de IA** (`Assistant`, Fernando, 2026-12-02; plan en
`docs/2026-12-02/PLAN_ASISTENTE_IA.md`): botón flotante abajo a la derecha
(`layouts/_assistant`, `data-turbo-permanent`, `assistant_controller.js`)
que responde **cómo usar el sistema** con las guías de ayuda, sin RAG:
índice fijo de todas las guías (en caché del API) + la guía de la pantalla
actual (`<meta name="assistant-screen">`) + la herramienta `read_guide`
(`Assistant::Knowledge`; sin las de submódulos de un desarrollo apagado).
- **Solo administradores** y solo con el desarrollo cotizado aparte
  «Asistente de IA» activo (`PaidFeature` `ai_assistant`,
  `AssistantPolicy`; el usuario 1 lo ve aunque esté apagado).
- **Modelo**: Haiku 5.5 por defecto; Sonnet 5.5 con alerta de costo (unas
  20 veces), solo para esa conversación. Esfuerzo `low`; Haiku sin
  razonamiento. Precios en `Assistant::MODELS`.
- **Tope mensual** (`Assistant.monthly_cap`, US$10 al inicio, por mes de
  Tegucigalpa, los dos modelos juntos); al llegar no envía. Hasta 10
  preguntas por minuto por usuario. Sin tope de mensajes por conversación.
- **Controles del usuario 1** en Centro de control → Reportes del
  Asistente de IA (Fernando, 2026-12-03), en `ControlSetting`, auditados:
  - **Interruptor general** (`assistant_on`): apagado, nadie tiene el
    asistente, el usuario 1 tampoco (`AssistantPolicy`).
  - **Tope del mes** (`assistant_monthly_cap`, mayor que 0 y menor que
    US$10,000): cuenta de inmediato.
  - **«Reiniciar contador»** (`assistant_spend_reset_at`; p. ej. al
    conectar una clave nueva): el tope cuenta desde ese momento; el día 1
    vuelve a contar el mes entero. Lo gastado no se borra.
- **Texto solo mientras dure la conversación**: una por usuario;
  «Terminar conversación» (con confirmación), cerrar sesión o 24 h sin
  mensajes la borran. `AssistantUsage` guarda tokens y costo, sin texto.
  Mensajes y conversación no se auditan (la auditoría guardaría el texto).
- **Responde aparte** (`AssistantReplyJob`, adaptador `:async` en el mismo
  proceso) y el texto llega por `AssistantChannel` mientras se escribe.
- **Tono** (Fernando, 2026-12-24: «mucho más gentil y cálido … que no
  parezca que está regañando»): `Assistant::Prompt`, «How you sound»; dice
  qué pasó, no de quién fue la culpa. Los avisos del panel (`assistant.*`
  en `es.yml`) hablan igual.
- **Lee la auditoría** (Fernando, 2026-12-24) con la herramienta
  `read_audit` (`Assistant::AuditTrail`), solo cuando la pregunta lo pide:
  qué pasó, qué efecto tiene, cómo corregirlo y la mejor práctica. Lee lo
  que el administrador ve en Auditoría, hasta 40 eventos por vez. **Sale al
  servicio de IA** con nombres y montos (confirmado por Fernando, 2026-12-24); nunca DNI, RTN, teléfonos, correos,
  direcciones, cuentas, claves ni lo técnico de un error (`PRIVATE`,
  `WRITTEN`): una columna nueva con un dato así se agrega ahí.
- **Guardarraíles** (`Assistant::Prompt`, fijos en el código): sin código ni
  detalles del desarrollo, de los datos del negocio solo la auditoría, solo el
  sistema, sin rodeos, sin adivinar, lo del usuario es siempre pregunta.
  Las frases exactas están en `assistant.refusals`. **El servidor revisa
  cada respuesta** (`Assistant::CodeGuard`): con código se reemplaza por
  `assistant.refusals.not_designed`.
- **Créditos**: el ícono de monedas dice solo lo gastado este mes y lo que
  queda del tope; el detalle por modelo y por usuario, la clave
  («Configurada (…abcd)») y «Probar conexión» (gratis: lee el modelo) en
  Configuración del sitio. La clave vive solo en `ANTHROPIC_API_KEY`
  (Render).
- **Enviar reporte al desarrollador** (`AssistantReport`,
  `AssistantReportJob`, `Assistant::Reporter`): la IA escribe un resumen
  «Posible problema» para el usuario y, para el desarrollador, qué intentó,
  qué esperaba, qué pasó y los pasos; se guarda la conversación completa
  (la única excepción), la pantalla, el navegador y la versión
  (`RENDER_GIT_COMMIT`). Si la IA falla, el reporte llega sin resumen.
  Centro de control → «Reportes del Asistente de IA», nuevo o resuelto.
- Nada de esto cambia datos, y del negocio solo ve la auditoría. Pantalla nueva = su
  guía: el asistente la conoce sola.

**Cierres diarios** (Compra de café, Comercialización y Préstamos;
Fernando, 2026-11-23): flechas al día anterior y siguiente junto a la fecha
(`shared/_day_picker`, nunca después de hoy); **«Confirmar cierre»**
(`DailyCloseConfirmation`, uno por módulo y día, quién y cuándo, **sin
candado**; lo confirma quien ve ese cierre y solo un administrador lo
quita); y en los de Compra de café y Comercialización, **«Combustible del
día»** (`shared/_fuel_day`): los despachos de combustible de la empresa a
los vehículos ese día (cada uno con «Abrir»), «Despachar combustible» y **«Cerrar combustible del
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
