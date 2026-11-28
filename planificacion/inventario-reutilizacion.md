# Inventario de reutilización para FIM

Fase 0 · Fecha: 2026-11-27 · Elaborado con asistencia de IA (estado `borrador-ia`), pendiente de revisión del profesor.
Alcance: solo lectura (ficheros + `git remote/log/ls-files`; `gh` en modo lectura para LeanLab). Ningún repositorio de origen se ha modificado y en la Fase 0 no se ha copiado ningún componente.

Acciones: **copiar** (casi literal), **adaptar** (cambios relevantes), **referencia** (inspiración o enlace, sin copia), **desde cero**. Todo lo que se copie o adapte se registrará en [procedencia.md](procedencia.md) y se agrupará en `_extensions/fim/` (ADR-006).
No se ha ejecutado ningún test, build ni render en los repositorios de origen: **las afirmaciones «tiene tests» no implican «los tests pasan»**.

## 0. Repositorios localizados

| repo | ruta local | remoto | HEAD | licencias | tipo Quarto |
|---|---|---|---|---|---|
| resistencia | `~/Proyectos/resistencia` | github.com/me1catrr/resistencia | `3b2d487` (2026-10-26) | código MIT (`LICENSE`), contenidos CC BY-SA 4.0 (`LICENSE-CONTENIDO`), `CITATION.cff` | `website` |
| resonancia | `~/Proyectos/resonancia` | github.com/me1catrr/resonancia | `4491572` (2026-11-10) | MIT + CC BY-SA 4.0, `CITATION.cff` | `website`, `freeze: auto` |
| juliado | `~/Proyectos/juliado` (= `JuliaDo`, mismo directorio: APFS no distingue mayúsculas) | github.com/me1catrr/juliado | `ae22b88` (2026-11-02) | MIT + CC BY-SA 4.0 (el `LICENSE-CONTENIDO` se titula aún «Licencia del contenido de Resonancia») | `website` |
| claudedo | `~/Proyectos/claudedo` (= `ClaudeDo`, mismo directorio) | github.com/me1catrr/claudedo | `e91d5e6` (2026-11-02) | MIT + CC BY-SA 4.0 (mismo título heredado de Resonancia) | `website` |
| leanlab | **no hay copia local** | github.com/me1catrr/leanlab (público) | `7f62214` (2026-11-25, remoto) | MIT + `LICENSE-CONTENIDO` propio | **`book`**, `output-dir: _book` |
| lametrica (hallazgo extra) | `~/Proyectos/lametrica` | github.com/me1catrr/lametrica | `748b5fc` (2026-10-23) | **sin LICENSE versionado** | — |
| fim (destino) | `~/Proyectos/fim` | — | `b7f4df8` | sin licencia (decisión pendiente del propietario) | `book`, `execute.enabled: false` |

Nota de licencias: todo es del mismo autor, así que el propietario puede reutilizar libremente; aun así, el registro de procedencia debe conservar el aviso MIT en el código copiado y, si se copia **contenido** CC BY-SA, FIM quedaría obligado a ShareAlike salvo decisión expresa del titular. FIM no tiene licencia: no añadirla sin consulta (CLAUDE.md).

## 1. resistencia (fuente principal de infraestructura) — HEAD `3b2d487`

Licencia de todo lo de esta tabla: código MIT (salvo `preguntas.yml`/plantilla: contenido CC BY-SA 4.0).

| componente | ruta | líneas | tests asociados | dependencias | acción | adaptaciones para FIM |
|---|---|---|---|---|---|---|
| Filtro bloques didácticos | `scripts/lua/bloques.lua` | 145 | ninguno automatizado (página `pruebas/web/componentes.qmd`) | CSS `.bloque-*` de `resistencia.css`; usa `quarto.project.directory` para `figura-tikz` | **copiar** | Prefijo de clases (`.bloque-*` vale; tokens `--r-*` → `--fim-*`); revisar rótulos (añadir p. ej. «Convenio de signos», «Verificación»); la parte `Image`/`figura-tikz` solo si se adopta TikZ |
| Shortcode `pregunta` (banco YAML) | `scripts/lua/pregunta.lua` | 155 | indirectos (DOM tests de ejercicios) | genera divs para `ejercicios.lua`; lee `pruebas/referencia/<n>.json` (ruta fija) | **adaptar** | Ruta del JSON de referencia (FIM: p. ej. `tests/referencia/` o `code/referencia/`); esquema YAML documentado |
| Shortcode `num` | `scripts/lua/num.lua` | 98 | — | JSON de referencia (ruta fija `pruebas/referencia/`) | **adaptar** | Cambiar ruta base; mantener «si falta, el render falla» |
| Shortcode `codigo` (regiones) | `scripts/lua/codigo.lua` | 70 | — | ninguno (lee ficheros del proyecto) | **copiar** | Ninguna salvo ejemplos (`code/julia/…`, `code/python/…`). Encaja con «lo que se ve es lo que se prueba» |
| Filtro referencias al final | `scripts/lua/referencias.lua` | 116 | — | `bibliography`, `citation-location: margin` | **adaptar** | Fusionar con la versión de resonancia (129 l.), que incluye el arreglo del índice lateral `#toc-bibliography`. Requiere `references/*.bib` real (no inventar) |
| Recuadro versión/estado | `scripts/lua/version_tema.lua` | 120 | — | `_versiones.yml` (metadata-files), `git` en tiempo de render (`pandoc.pipe`), `os.exit(1)` si falta entrada | **adaptar** | `tema-id` → `capitulo-id` (F00–F05); estados (`borrador IA · revisión pendiente`); en CI necesita `fetch-depth: 0` |
| Carga global de JS | `scripts/lua/recursos_globales.lua` | 27 | — | `modo-clase.js` vía `quarto.project.offset` + `/recursos/js/` | **adaptar** | Ruta `assets/js/`; decidir si FIM quiere modo clase |
| Filtro ejercicios | `scripts/lua/ejercicios.lua` | 170 | DOM tests en JS | `ejercicios.js` (módulo, ruta `/recursos/js/ejercicios.js`) + CSS `.ej-*` | **adaptar** | Ruta `assets/js/`; tipos (añadir quizá `matriz`/`vector` para K y u) |
| Interfaz ejercicios | `recursos/js/ejercicios.js` | 366 | `ejercicios.dom.test.js` (262) + `test/dom-falso.js` (140) | `ejercicios-core.js`; `localStorage` con try/catch | **copiar** | Clave de almacenamiento `resistencia.*` → `fim.*`; textos |
| Lógica pura de corrección | `recursos/js/ejercicios-core.js` | 122 | `ejercicios-core.test.js` (119) | ninguna | **copiar** | Ninguna (tolerancias abs/rel ya explícitas) |
| Modo clase | `recursos/js/modo-clase.js` | 156 | `modo-clase.test.js` (47) | selector `#quarto-header .navbar-container, #quarto-header nav` (**navbar de website**); `.bloque-para-clase`, `.bloque-pausa` | **adaptar** | En `book` no hay navbar por defecto: anclar el botón a `#quarto-sidebar`/título; clave `fim.modoClase` |
| Tensor de tensiones 3D (JS puro) | `recursos/js/tensiones.js` | 235 | `tensiones.test.js` (198, contrasta con `e01.json`) | ninguna | **adaptar** (F01) | Convenios ya alineados con Julia/Python; renombrar a módulo FIM; unidades MPa·mm (coherentes, justificar frente a SI) |
| Simulaciones OJS E01 | `recursos/js/sim/ojs-e01.js` | 351 | `ojs-e01.test.js` (190) | `../tensiones.js`; Observable `Inputs`/`Plot` de Quarto | **referencia** / adaptar parcial | Patrón «física en módulo puro + celda OJS solo dibuja». **Riesgo**: verificar que OJS funciona con `execute.enabled: false` y si `Plot` se carga de CDN |
| Prueba de contraste | `recursos/js/contraste.test.js` | 67 | es un test | lee `$r-*` de `claro.scss`/`oscuro.scss` | **adaptar** | Leer tokens `--fim-*` de `fim.css` (o pasar FIM a SCSS claro/oscuro) |
| Tema claro/oscuro | `recursos/css/claro.scss`, `oscuro.scss` | 45 + 51 | contraste.test.js | Bootstrap/cosmo | **adaptar** | Paleta FIM (`--fim-ink`, `--fim-accent`…); FIM hoy solo tiene tema claro |
| Hoja de estilos | `recursos/css/resistencia.css` | 288 | — | tokens `--r-*` | **adaptar** | Llevar a `assets/css/fim.css` solo los bloques `.bloque-*`, `.ej-*`, `.sim-*`, `.version-*`, `:focus-visible`, `@media print`/móvil; **no** `.t3d-*` ni `.portada-*` salvo necesidad |
| Generador de navegación | `scripts/generar_estructura.py` + `temario.toml` | 358 + 176 | `pruebas/herramientas/test_generar_estructura.py` (123) | stdlib (`tomllib`, Python ≥ 3.11) | **adaptar** (fuerte) / referencia | Escribe `website.navbar/sidebar` (l. 229) → en FIM sería `book.chapters`; CLAUDE.md prohíbe esqueletos de capítulos: usar solo el modo `--comprobar` y añadir validación de sesiones = 240 min |
| Guarda post-render | `scripts/no_publicar.py` | 59 | `test_no_publicar.py` (51) | asume `_site/` | **referencia** | FIM ya tiene `scripts/check_site.py` que desde la Fase 0 rechaza `privado/` y `planificacion/` en `_book/`; incorporar solo la lista de PDF autorizados si se quiere |
| Oráculo Julia → JSON | `scripts/generar_referencia_e01.jl` + `pruebas/referencia/e01.json` | 216 + 1177 | consumido por tests JS y Python | `Resistencia.jl`, stdlib (`LinearAlgebra`, `Random`); escritor JSON propio | **adaptar** (patrón clave) | Plantilla de `generar_referencia_fNN.jl` para FIM.jl; JSON con bloque `convenciones` (signos, unidades, índices) |
| Paquete Julia | `Resistencia.jl/` (`src/Tensiones.jl` 272, `test/runtests.jl` 205, `ejemplos/`) | ~560 | `runtests.jl` | Julia ≥ 1.10, solo stdlib | **adaptar** (F01) | Módulo `Tensiones` reutilizable casi literal en `code/julia/FIM.jl`; nombre de paquete/UUID nuevos |
| Paquete Python | `python/resistencia/tensiones.py` (240) + `tests/` (218) | ~460 | `unittest`, contraste con `e01.json` | **numpy** (sin `pyproject`/requirements en `python/`) | **referencia** (F01) | Solo como contraste independiente (ADR-001); documentar entorno virtual y versión de numpy si se usa |
| Plantilla de simulación | `simulaciones/_plantilla.qmd` | 75 | — | OJS, `.sim-caja`, `.hipotesis` | **adaptar** | Secuencia FIM (principios → formulación → manual → implementación → verificación); añadir «predicción antes de simular» y alternativa sin JS |
| Banco de preguntas E01 | `temas/e01-tensiones-espacio/preguntas.yml` | 564 | — | `pregunta.lua` | **referencia** | Es contenido CC BY-SA de otra asignatura: enlazar, no copiar; usar como ejemplo del esquema |
| Workflow | `.github/workflows/publish.yml` | 69 | ejecuta tests | `push` a main, despliegue Pages, Quarto 1.10.19 | **referencia** | FIM ya tiene su workflow bloqueado por `ENABLE_PAGES`; tomar solo los pasos del trabajo `pruebas` (node --test, unittest, `--comprobar`). **No** importar el disparador `push` ni el despliegue |
| Perfil de pruebas | `_quarto-pruebas.yml` + `pruebas/web/{componentes,ojs-minimo}.qmd` | 8 + 70 | render a `_site-pruebas` | — | **adaptar** | `output-dir: _book-pruebas`; útil para probar componentes sin tocar el libro |
| Revisión en navegador | `scripts/lib/navegador.mjs`, `revisar_navegador.mjs`, `captura.mjs` | 115 + 48 + 52 | — | chrome-headless-shell en `~/Library/Caches/ms-playwright` (**ruta de macOS/usuario**), servidor http propio | **referencia** | Ruta dependiente del equipo; no apto para CI tal cual |
| TikZ | `scripts/compilar_tikz.py` | 177 | `test_compilar_tikz.py` (77) | LaTeX instalado | **referencia** (posterior) | Solo si FIM adopta figuras TikZ |
| Metadatos | `LICENSE`, `LICENSE-CONTENIDO`, `CITATION.cff` | — | — | — | **referencia** | Modelo para cuando el propietario decida licencia de FIM |
| `package.json` | raíz | 9 | — | sin dependencias, `node --test` | **copiar** | Glob `assets/js/**/*.test.js` |

## 2. resonancia — HEAD `4491572`

| componente | ruta | líneas | tests | dependencias | acción | adaptaciones |
|---|---|---|---|---|---|---|
| Filtro ejercicios | `scripts/ejercicios.lua` | 66 | — | **inserta `ejercicios.js` en línea** en cada página | **referencia** | Preferir la versión de resistencia (módulo, núcleo separado, 9 tipos, niveles) |
| Filtro referencias | `scripts/referencias.lua` | 129 | — | `styles.css` oculta `#bibliography` | **adaptar** (fusión) | Aporta el arreglo del TOC; combinar con la de resistencia |
| `ejercicios.js` | `recursos/js/ejercicios.js` | 393 | `ejercicios.test.mjs` (49), `ejercicios.dom.test.mjs` (177) | IIFE, `localStorage` | **referencia** | Aporta `::: {.retro}` y parser «3,07·10^-2»: portar esas dos ideas al núcleo de resistencia |
| Utilidades JS | `recursos/js/{matematicas,vibraciones,senales,procesado}.js` | 402/272/222/437 | `*.test.mjs` (218/154/119/194) | ninguna | **referencia** | `matematicas.js` l. 331: masa/rigidez de cadena de muelles (1 GDL por nodo); útil como ejemplo F04 de muelles, no como rigidez de barras/vigas |
| Estilos | `styles.css` | 473 | — | tokens `--r-*`, `--caja-*` sobre clases de Quarto (`.theorem`, `.definition`, `.callout`) | **referencia** | Ideas: cajas `def/thm/exm`, tablas de índice (`--indice-*`), `.figura-ancha/media`; FIM ya define su CSS |
| Temario con duraciones | `temario.yml` | 377 | — | — | **referencia** | Esquema `duracion: {lectura, practica}` y `duracion_temas`; FIM necesita otro esquema: actividades + descanso por sesión = 240 min |
| Generador estructura | `scripts/generar_estructura.jl` | 637 | `--comprobar` | **YAML.jl** (paquete externo), `website` | **referencia** | Para FIM, preferir versión Python stdlib (resistencia) |
| Guarda post-render | `scripts/no_publicar_docs.ts` (+ test) | 25 + 48 | sí | Deno/TS de Quarto | **referencia** | Cubierto por `check_site.py` |
| Viga Euler–Bernoulli | `Resonancia.jl/src/viga.jl` | 107 | en `runtests.jl` | stdlib | **referencia** | Ecuaciones características (dinámica); no es rigidez estática. Útil solo para F05 «transición al MEF» |
| Modal / matrices | `Resonancia.jl/src/modal.jl`, `estructuradas.jl` | 151 / ~200 | sí | `LinearAlgebra`, `SparseArrays` | **referencia** | `cadena_masas_muelles`, `edificio_cortante` (matrices tridiagonales); nada de barra/viga/pórtico con transformación de coordenadas |
| Plantilla de unidad | `mse/m06-vibraciones-ii/index.qmd` | 718 | — | OJS + `vibraciones.js` | **referencia** | Estructura: Objetivos y prerrequisitos → Teoría breve (M6.x con anclas) → Práctica guiada → «Pídeselo a Claude» → Ejercicios → «La doy por superada si…». M6.6 «Elementos finitos: elemento viga, ensamblaje…» está **vacío («Pendiente»)** |
| Entorno Python | `pyproject.toml` + `uv.lock` | 20 | Playwright/pytest en `pruebas/web/*.py` (5 ficheros, ~514 l.) | matplotlib, pandas, scipy, openpyxl, playwright | **referencia** | Demasiadas dependencias para FIM en Fase 1; modelo de grupo `dev` si se añade Playwright |
| Workflow | `.github/workflows/publish.yml` | 35 | ninguno | `push` a main, `contents: write`, publica en `gh-pages` | **referencia** (no usar) | Contradice las restricciones de FIM |

Ruido: `resonancia/.claude/worktrees/` existe en disco (no versionado) con copias de ficheros; excluirlo de cualquier búsqueda.

## 3. juliado y claudedo (JuliaDo / ClaudeDo)

**juliado** — HEAD `ae22b88`. Web de autoformación en Julia en tres niveles (J1 esencial, J2 datos, J3 computación científica; 25 unidades), cada una con teoría breve, práctica guiada con pestañas Julia/Python, «Pídeselo a Claude» con «Verifica», ejercicios y diapositivas. Incluye **otra copia de `Resonancia.jl` (v0.9.0)** y un `Project.toml` con ~22 paquetes (CairoMakie, DataFrames, OrdinaryDiffEq…). Reutilizable para F00:

| componente | ruta | líneas | acción | notas |
|---|---|---|---|---|
| Unidad J1.1 Entorno (`juliaup`, modos del REPL, `--project=.`, VS Code, Pluto) | `j1-esencial/j1-1-entorno/index.qmd` | 294 | **referencia** (enlace) | Base para F00 «puesta a punto»; enlazar en lugar de copiar; tiempo orientativo por actividad ya desglosado (60 min) |
| J1.2 Paquetes, J2.1 Proyectos (entornos, Manifest) | `j1-esencial/j1-2-paquetes/`, `j2-datos/j2-1-proyectos/` | 300 / 309 | **referencia** | Entornos de proyecto Julia (exigido por CLAUDE.md de FIM) |
| J3.3 Álgebra numérica | `j3-computacion/j3-3-algebra-numerica/index.qmd` | 344 | **referencia** | Resolver sistemas sin inversa, condicionamiento: prerequisito de F04 |
| Formato «Pídeselo a Claude» + «Verifica» | en cada unidad | — | **adaptar** (patrón) | Prompt acotado + lista de comprobaciones (valor calculado a mano, semilla, `git diff`, unidades) |

**claudedo** — HEAD `e91d5e6`. Web de IA aplicada (C0–C9: fluidez en IA, Claude web, terminal, Git y worktrees, Claude Code, programación asistida, informes, CLAUDE.md/skills/hooks/MCP, automatización, API). Separada de resonancia (`resonancia@f677c80`). Cada unidad declara la versión de Claude Code verificada.

| componente | ruta | líneas | acción | notas |
|---|---|---|---|---|
| C5 Programación asistida (ciclo explorar→planificar→implementar→probar→revisar; prompts con criterios de aceptación; tests como contrato pytest/Julia Test; cuándo verificar a mano) | `c5-programar/index.qmd` + `_ejemplo/{julia,python}` | 557 | **referencia** (enlace) | Núcleo de la metodología de programación asistida de FIM |
| C2 Terminal, C3 Git y worktrees | `c2-terminal/`, `c3-git/` | 1015 / 639 | **referencia** | Prerrequisitos de F00; `_ejemplo/proyecto-viga` es un mini-proyecto Quarto `type: default` con script + tests + informe: **modelo de plantilla de informe del alumnado** (adaptar) |
| C4 Claude Code, C7 CLAUDE.md/skills/hooks/MCP | `c4-claude-code/`, `c7-extender/` | 552 / 600 | **referencia** | Versionado explícito (2.1.309 doc / 2.1.306 local): enlazar, no copiar (caduca) |
| Registro de comandos verificados | `_curso/comandos.yml` + `hoja-consulta.qmd` + `scripts/generar_hoja.jl`, `auditar_claude.jl` | 1067 + 127 | **referencia** | Modelo para una chuleta F00 con `verificado_en` |
| Indicador de versión | `scripts/version_unidad.lua` | 41 | **referencia** | Variante simplificada de `version_tema.lua` |

Licencia de ambos: MIT + CC BY-SA 4.0 (texto de `LICENSE-CONTENIDO` heredado con el nombre «Resonancia»: incoherencia a señalar al propietario si se cita).

## 4. LeanLab

- **No existe copia local**: `ls ~/Proyectos` no lo muestra; ninguna carpeta con `lakefile.lean`, `lakefile.toml` o `lean-toolchain` bajo `~/Proyectos` (prof. ≤ 3) ni bajo `~` (prof. ≤ 4, excluido `Library`).
- **Sí existe en GitHub**: `me1catrr/leanlab` (público, MIT; creado 2026-11-25; HEAD remoto `7f62214` «S5: primeros componentes del Laboratorio de código»). Descripción: «LEANLAB · Scientific Software Verification & Engineering — libro abierto sobre cómo justificar la confianza en el software científico (TEST · PROOF · CROSS · BENCH)».
- Lean: `lean/lean-toolchain` = `leanprover/lean4:v4.36.0`; `lakefile.toml` requiere `mathlib` `rev = "v4.36.0"` (manifest: `fc4f59e577fe…`) y `subverso` `verso-v4.36.0`.
- Qué formaliza: `LeanlabBook/F01/Indice.lean` demuestra sobre ℕ propiedades del índice multiplexado `idx C n c = n*C + c` (acotación, recuperación de (n,c), inyectividad, cobertura, correspondencia base 0/base 1); `N01/Bytes.lean` sobre lectura de bytes (BrainVision). Oráculo ejecutable `f01_tabla` → JSON para contraste CROSS con Julia/NumPy.
- Interés para FIM (**referencia**): es el único proyecto `type: book` (`book/_quarto.yml`, `output-dir: _book`, `resources: assets/js/, assets/datos/`, lista `render` explícita) — su organización `assets/` coincide con FIM. También `scripts/check-publication.sh`, `check-site.sh`, workflows `publication-guard.yml` (gitleaks sobre todo el historial; descarga binario: dependencia de red) y `verificacion.yml`, y la metodología TEST/PROOF/CROSS/BENCH, alineada con el contraste Julia/Python/JS que pide FIM. No hay nada de mecánica estructural.

## 5. Dependencias cruzadas

```
ejercicios.lua ──► assets/js/ejercicios.js ──► ejercicios-core.js
      ▲                     └─ CSS .ej-*   (tests: core + dom + dom-falso.js)
pregunta.lua ──► preguntas.yml ─┐
num.lua ────────────────────────┴─► JSON de referencia ◄── generar_referencia_*.jl ◄── FIM.jl
                                          ▲
                        tests JS (tensiones.test.js) y Python (unittest) contrastan contra él
bloques.lua ──► CSS .bloque-*  (y .bloque-para-clase/.bloque-pausa ◄── modo-clase.js)
recursos_globales.lua ──► modo-clase.js ──► navbar (website) ⚠
version_tema.lua ──► _versiones.yml + git (fetch-depth: 0 en CI) + CSS .version-*
referencias.lua ──► bibliography .bib + citation-location: margin (+ CSS que oculta #bibliography)
codigo.lua ──► ficheros reales en code/julia, code/python (#region/#endregion)
contraste.test.js ──► tokens de color (scss o fim.css)
sim/ojs-*.js ──► tensiones.js + OJS (Inputs/Plot) ⚠ execute.enabled:false
```

Orden de filtros a respetar (resistencia): `version_tema`, `referencias`, `bloques`, `quarto`, `ejercicios`, `recursos_globales`; shortcodes `num`, `codigo`, `pregunta`. En FIM: añadir `project.resources: assets/js/**/*.js` excluyendo `*.test.js` y `assets/js/test/**`.

## 6. Orden recomendado de incorporación (Fase 1)

1. `package.json` + `codigo.lua` + `bloques.lua` y su CSS (sin dependencias; validar con `check_site.py` y página de pruebas fuera de `book.chapters`).
2. `ejercicios-core.js` → `ejercicios.js` → `ejercicios.lua` con `dom-falso.js` y tests `node --test`; CSS `.ej-*`; clave `fim.*`.
3. Perfil `_quarto-pruebas.yml` (`_book-pruebas`) para componentes; prueba de contraste adaptada a tokens FIM.
4. `version_tema.lua` + `_versiones.yml` (estado «borrador pendiente de revisión»), ajustando CI `fetch-depth: 0`.
5. Núcleo científico: `code/julia/FIM.jl` (Tensiones adaptado) + `generar_referencia_f01.jl` + JSON + `num.lua`/`pregunta.lua` + contraste JS (el paquete Python de resistencia queda como documentación, ADR-001).
6. `referencias.lua` fusionado, solo cuando exista bibliografía verificada en `references/`.
7. Después: OJS (tras verificar con página mínima), modo clase adaptado a `book`, generador/validador de sesiones de 240 min.

## 7. Riesgos

- **Rutas fijas**: `/recursos/js/…` en `ejercicios.lua`/`recursos_globales.lua`; `pruebas/referencia/` en `num.lua`/`pregunta.lua`; `~/Library/Caches/ms-playwright` en `navegador.mjs` (macOS y usuario concreto).
- **Asumen `type: website`**: `generar_estructura.py` (escribe `website.navbar/sidebar`), `generar_estructura.jl`, `modo-clase.js` (navbar), `no_publicar.py` y `test_html_sitio.py` (`_site/`), workflows de resistencia/resonancia (despliegue en push).
- **Red/CDN**: OJS (`Plot` puede cargarse desde jsDelivr según versión de Quarto: verificar); gitleaks de LeanLab descarga un binario; MathJax ya es CDN en FIM.
- **`execute.enabled: false`**: comprobar que no desactiva celdas `{ojs}` antes de depender de ellas; resonancia usa `freeze: auto` (no trasladable).
- **No probado/no verificado aquí**: no se ejecutó ningún test; resistencia indica pendientes (pruebas Julia, pytest y navegador en CI). `python/` de resistencia no declara dependencias (numpy implícito).
- **Duplicación**: `Resonancia.jl` existe en resonancia (v0.10.0) y juliado (copia v0.9.0); no crear una tercera copia.
- **Contenido CC BY-SA** (bancos de preguntas, unidades): copiar arrastra ShareAlike; preferir enlaces.
- `git` invocado en render por `version_tema.lua` (falla silenciosa si no hay historial).

## 8. Desde cero (no existe nada aprovechable)

Búsqueda `grep -rilE "assem|ensambl|rigidez|stiffness"` en `*.jl, *.py, *.js, *.mjs, *.ts, *.lua`:

- resistencia, claudedo: **sin coincidencias**.
- resonancia / juliado / matematicado: solo matrices de rigidez de **muelles en cadena y edificio de cortante** (`estructuradas.jl`, `sensibilidad.jl`, `matematicas.js` l. 331), sin elementos barra/viga ni transformación local→global.
- **lametrica** (`julia/src/ElementoLamina.jl`, 303 l.): `rigidez_elemento` (lámina 20×20), `ensamblar` por tripletes COO → `sparse`, `resolver_estatica(K, F, fijos)` por partición de GDL libres. Es el único ensamblaje matricial real; sirve de **referencia de patrón** (no de código: otro elemento y **sin licencia versionada**).

Por tanto, FIM debe crear:

1. **`code/julia/FIM.jl`** matricial: barra 2D (armadura), viga Euler–Bernoulli 2D, pórtico 2D (3 GDL/nodo); matrices locales, transformación `T`, ensamblaje por tabla de conectividad, condiciones esenciales por partición, reacciones, esfuerzos de extremo; detección de mecanismos (rango/condición de K reducida) antes de resolver; `solve` sin inversas.
2. **Contraste con resultados de CALFEM** guardados como datos con procedencia (ADR-001, revisión del 2026-11-28: el código Python o MATLAB es documentación y no se mantiene código docente en esos lenguajes) y **tests científicos** (ver [benchmarks.md](benchmarks.md)): equilibrio global, simetría y semidefinición de K, modos de sólido rígido (núcleo de K libre = 3 en 2D), energía `½uᵀKu = ½Fᵀu`, casos límite (barra simple, voladizo `PL³/3EI`, pórtico de referencia manual), contraste Julia/Python vía JSON.
3. **Método de la flexibilidad (F03)**: utilidades de integrales de Mohr/Maxwell–Betti y matriz de flexibilidad; nada existente.
4. **`assets/js/rigidez.js`** (puro, sin DOM) + tests `node --test` contra el JSON de Julia, y su interfaz en `interactive/` (pórtico paramétrico, predicción antes de simular, alternativa textual).
5. **Generador de referencia** `generar_referencia_f04.jl` (patrón de `generar_referencia_e01.jl`).
6. **Plantilla de sesión de 240 min** (objetivos observables, prerrequisitos, actividades con duración y descanso, validador de suma) — solo existen esquemas de duración en resonancia/juliado.
7. **Plantilla de informe del alumnado** (Quarto `type: default` con hipótesis, unidades, verificación y registro del uso de IA); solo hay un esqueleto genérico en `claudedo/c2-terminal/_ejemplo/proyecto-viga`.
8. Bibliografía de FIM en `references/` (verificada, no inventada) y registro de procedencia (`PROCEDENCIA.md` o similar con repo, commit, archivo, licencia, cambios).
