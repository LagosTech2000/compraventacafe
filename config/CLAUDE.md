# Seguridad y carga

Límites, proxies, caché, compresión, tiempos de consulta, bloqueo optimista y CI.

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
