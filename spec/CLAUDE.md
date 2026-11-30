# Specs

Comandos en el CLAUDE.md raíz. Muchas reglas de pantalla tienen su spec que las revisa: los CLAUDE.md de cada carpeta dicen cuál.

**Todo cambio lleva specs** (Fernando, 2026-10-12). Lo que pasa en pantalla
con JavaScript (controladores Stimulus) se prueba con un system spec en
`spec/system/` (`type: :system`, `sign_in_as(user)`, ver
`spec/support/system.rb`), incluidos casos como vaciar un campo. Chrome se
instala una vez en WSL; `BROWSER_PATH` apunta a otro si hace falta. El
concern de direcciones se llama `HasAddress` porque `Addressable` es una gema
que trae Capybara.
