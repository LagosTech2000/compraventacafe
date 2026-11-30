# Action Cable: actualizaciones en vivo y usuarios conectados

Adaptador `async` (un proceso). Los canales del lector de huella: `app/controllers/fingerprint_bridge/CLAUDE.md`.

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
