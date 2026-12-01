# Seguridad

## Reportar una vulnerabilidad

No abra un issue público. Use el reporte privado de GitHub:
pestaña **Security → Report a vulnerability** de este repositorio.

Incluya qué encontró, cómo reproducirlo y qué datos podría exponer. Se
responde en un plazo de 3 días hábiles.

## Qué se protege

- Ningún secreto vive en el repositorio: en producción todo llega por
  variables de entorno, y en desarrollo PostgreSQL conecta por socket Unix.
- El CI revisa cada cambio con Brakeman, bundler-audit e `importmap audit`,
  y un cambio con el CI en rojo no se despliega.
- GitHub revisa los secretos subidos por error y bloquea el push que los
  contiene.
- Las dependencias se actualizan cada semana con Dependabot.

## Versiones con soporte

Solo la rama `production`, que es la que corre en el servidor.
