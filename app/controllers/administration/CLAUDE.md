# Administración (`administration`)

Personas, fincas y zonas de Administración, fusionar personas, respaldo, centro de control y documentos privados. Mantenimiento de datos: `app/models/maintenance/CLAUDE.md`. Permisos y usuarios: `app/policies/CLAUDE.md`.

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

### Contrato de finalización (Centro de control, Fernando, 2026-12-24)

- `CompletionContract`, pestaña propia del Centro de control (solo el
  usuario 1): escribe el texto, el monto, cómo se paga y qué administrador
  firma; vista de prueba; activar y desactivar; registrar el pago; su firma;
  anular; PDF. **El texto, los nombres, los DNI y el monto viven solo en la
  base**: nunca en el repositorio (specs con datos inventados), ni en
  Documentos privados, ni en la auditoría (`audit_skipped_attributes`), ni
  en los logs (`filter_parameters`), ni en el Asistente.
- **Tres pasos**: firma el cliente, paga (se registra a mano, no mueve
  dinero), firma el desarrollador (solo con el pago registrado).
- **Activo, el sistema queda en pausa para todos menos el usuario 1**
  (Fernando, 2026-12-26) hasta que el cliente firme o se desactive: quien
  firma solo puede leer, firmar o cerrar sesión; los demás ven «El sistema
  está en pausa» (`SystemPause`, `Authentication#require_open_system`, en el
  servidor). Desactivar conserva lo avanzado. Se abre y se quita en vivo.
- **«Pausar el sistema»** es un interruptor aparte en la misma pestaña
  (`ControlSetting#paused_at`), con contrato o sin él; un contrato firmado no
  lo apaga. Su mensaje se escribe ahí. A los administradores, además, desde
  cuándo usan el sistema (`first_used_on`) y que lo de la encuesta ya está
  (`survey_answered_for`); lo mismo sale arriba del contrato.
- Lo firmado no cambia: cada firma sella lo anterior (`client_seal`,
  `final_seal`; `intact?`). Cambiar el texto antes de la firma pide leerlo
  otra vez. Se puede anular antes de la segunda firma; el anulado se queda.
- La firma son puntos, no una imagen (`DrawnSignature`,
  `signature_pad_controller.js`). El PDF (`CompletionContractPdf`, Prawn)
  imprime lo mismo que la pantalla: `CompletionContractHtml` solo deja lo
  que los dos pueden mostrar.
- Quien firmó vuelve a descargar su copia en «Mi configuración».

### Documentos privados (Administración, Fernando, 2026-10-22)

- **Plantillas propias** (Fernando, 2026-12-26; las promete el adéndum):
  «Nueva plantilla» con nombre y **para qué se imprime** (`used_for`:
  préstamo o persona). Las de préstamo salen en el detalle del préstamo,
  «Otros documentos»; las de persona, en su ficha, «Imprimir documento»
  (`Administration::DocumentPrintsController`; pide crear en Personas) y no
  llevan variables del préstamo. No se borran: se desactivan. Una ya impresa
  no cambia de uso. La vista previa es la misma (`private_documents/_preview`).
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
