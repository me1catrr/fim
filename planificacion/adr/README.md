# Registro de decisiones de arquitectura (ADR)

Cada ADR documenta una decisión, su contexto y sus consecuencias. Los
identificadores son permanentes: una decisión revocada no se borra, se marca
como «Sustituida por ADR-xxx».

Estados posibles: **Propuesta** (pendiente de prototipo o confirmación),
**Aceptada**, **Sustituida**, **Rechazada**.

| ADR | Decisión | Estado |
|:--|:--|:--|
| [001](001-julia-lenguaje-principal.md) | Julia como único lenguaje docente; el código en MATLAB, Python u otros lenguajes es documentación y se adapta a Julia si hace falta | Aceptada (revisada el 2026-11-28) |
| [002](002-resultados-json-sin-ejecucion.md) | Cifras del libro desde JSON de referencia generado en Julia; `execute.enabled: false` | Aceptada |
| [003](003-svelte-aislado-condicionado.md) | Svelte + TypeScript + Vite en `interactive/`, aislado y condicionado a P02 | Propuesta |
| [004](004-mapas-maplibre.md) | MapLibre preferente para el mapa de contexto; teselas y términos verificados | Propuesta |
| [005](005-scrollytelling-closeread.md) | Closeread frente a implementación propia para *scrollytelling* | Propuesta |
| [006](006-extension-quarto-local.md) | Infraestructura editorial en una extensión local `_extensions/fim` | Aceptada |
| [007](007-clases-de-dato.md) | Clasificación visible de cada dato | Aceptada |
| [008](008-gobernanza-agents-claude.md) | `AGENTS.md` canónico; `CLAUDE.md` importa `@AGENTS.md` | Aceptada |
| [009](009-nucleo-julia-minimo.md) | Núcleo Julia mínimo para verificar prototipos antes de `FIM.jl` | Aceptada |
| [010](010-convenio-de-signos.md) | Convenio de signos y ejes (cortante según +ȳ en la cara positiva; y ↑ y z ← en la sección); coincide con CALFEM | Aceptada (2026-11-28) |
| [011](011-nomenclatura-fim-jl.md) | Nomenclatura descriptiva en español para `FIM.jl`, con correspondencia CALFEM | Aceptada en principio |
| [012](012-plano-transversal-y-sistema-2d.md) | Estructura transversal en el plano y–z (x = eje de seguimiento); sistema computacional 2D X₂D = −z, Y₂D = y | Aceptada (2026-11-28) |
| [013](013-bibliotecas-web-desde-cdn.md) | Bibliotecas del runtime de Quarto (OJS, Plot, Inputs, d3, MathJax) desde CDN, con alternativa útil sin JavaScript ni red | Aceptada (2026-11-28) |
| [014](014-politica-grafica-hibrida.md) | Política gráfica híbrida: SVG propio (base técnica), TikZ (matemática), FigureLabs (ilustración divulgativa) y JS + SVG (simulación), con prototipo P06 | Propuesta (2026-11-28) |

Plantilla: Contexto · Decisión · Alternativas consideradas · Consecuencias ·
Criterios de revisión.
