# Vistas: formularios, listas, ventanas e interfaz

Convenciones obligatorias de toda pantalla. Errores: `app/controllers/CLAUDE.md`; auditoría y validaciones de negocio: `app/models/CLAUDE.md`.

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
- **Nada se sale del ancho en celular** (Fernando, 2026-12-18): una
  rejilla lleva `grid-cols-1` en angosto (sin él, la columna crece con un
  nombre largo y `truncate` no corta); una fila de botones lleva
  `flex-wrap`; un monto no se parte (`whitespace-nowrap`); una tabla va en
  una caja con `overflow-x-auto`. `spec/system/mobile_width_spec.rb` abre
  cada pantalla a 390 px y falla si alguna es más ancha.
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
  Llevan también `effects` («Qué más cambia en el sistema») y
  **`formulas` («Cómo se calcula»)**: toda pantalla o proceso que calcula
  da sus fórmulas exactas, copiadas del código, con su redondeo (Fernando,
  2026-12-03: el usuario y el Asistente de IA no adivinan). **Cambiar un
  cálculo = cambiar su fórmula en la guía**; los ejemplos con cifras se
  comprueban contra el código en `spec/models/help_guide_spec.rb`.
- **Manual de usuario** (`/manual`, Fernando, 2026-12-26): el libro junto al
  «?», «Manual de usuario» en el menú y al pie de cada guía. Junta las
  mismas guías (`Manual::PAGES` dice en qué módulo y con qué permiso sale
  cada una; **pantalla nueva = agregarla ahí** o en `LEFT_OUT`) y las
  **tareas con ejemplo** (`ManualTask::CATALOG`, texto en `es.yml` bajo
  `manual.tasks`). Cada quien ve solo lo que puede usar. Los datos de los
  ejemplos son **inventados** (apellido «Ejemplo») y sus cuentas salen del
  código. Sin capturas de pantalla: el rediseño las dejaría viejas. El Asistente
  de IA también lee las tareas (`Assistant::Knowledge`). Hay de todos
  los módulos menos Administración.
- **Ancho de página**: el contenido llega a `max-w-[96rem]` para
  aprovechar monitores anchos; `form_surface_class` limita los formularios
  cortos a `max-w-5xl` salvo que pidan otro ancho. Los formularios de
  trabajo diario (nueva compra, facturar compras) usan todo el ancho con
  una columna lateral fija a la derecha (`@container` + `@5xl:`), que deja
  a la vista el cálculo o el pago y el botón de guardar. Los detalles con
  datos al lado (pesadas, ficha del productor) usan una columna lateral en
  `xl`/`lg`.
- **Barra del módulo**: cada módulo tiene su `_nav` (también
  `administration/_nav`, con lo que el usuario puede ver), que dibuja
  `shared/_module_nav` (Fernando, 2026-12-24): lo de todos los días como
  pestañas y el resto en **grupos con menú** (`ModuleNavHelper`,
  `nav_menu_controller.js`), cada página con su frase
  (`<módulo>.nav.groups` y `.hints` en `es.yml`). Un grupo con una sola
  página visible sale como pestaña. Agrupados: Comercialización, Préstamos,
  Control financiero y Administración; Compra de café y Fincas caben
  enteros. Empieza con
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

## Interfaz

- Responsive desde el inicio, en todas las pantallas.
- **Confirmar antes de mover dinero** (clienta, 2026-12-21: en todas las
  pantallas de dinero salvo el anticipo de la planilla interna): al
  guardar, la ventana «Revisa antes de guardar» (`shared/_payment_review`,
  `payment_review_controller.js`, `with_payment_review` en el `data:` del
  formulario) dice el monto, la cuenta ahora y después (lo que entra suma,
  `direction: "in"`; lo que sale resta), la cuenta destino en una
  transferencia y, si hay, lo que queda del documento. No sale cuando no
  se mueve dinero (a crédito, por cobrar, uso del negocio, monto 0) ni al
  editar. Una pantalla de dinero nueva la lleva; el system spec
  `money_confirmations_spec.rb` la prueba por módulo y `confirm_payment`
  la confirma en los demás specs.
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
