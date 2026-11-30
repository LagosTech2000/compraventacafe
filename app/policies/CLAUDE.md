# Permisos y usuarios

Quién puede ver, crear, editar y borrar; lo propio (`OwnedRecord`); reglas de usuarios.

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
