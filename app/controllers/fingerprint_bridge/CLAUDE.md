# Huella de las personas (lector ZK9500)

Servidor del lector de huella; el programa de Windows está en `tools/fingerprint_bridge` (ver su README). No confundir con la «Huella digital» de los usuarios (passkeys, `app/controllers/CLAUDE.md`).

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
