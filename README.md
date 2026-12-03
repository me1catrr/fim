# FIM · Fundamentos de Ingeniería Mecánica

**Bloque III: Fundamentos de Ingeniería Estructural**
*Del sólido deformable al Método de los Elementos Finitos*

Máster Universitario en Ingeniería Industrial · Universidad de Córdoba.
Profesor: Rafael Castro Triguero.

Repositorio público: <https://github.com/me1catrr/fim>.
**Sitio publicado en GitHub Pages:** <https://me1catrr.github.io/fim/>
(desde el 2026-11-28; se actualiza solo al lanzar a mano la publicación).
`main` está protegida: solo admite
cambios por PR con la CI en verde ([`planificacion/proteccion-main.md`](planificacion/proteccion-main.md)).
No sustituye a la guía docente oficial.

## Estado actual

Desarrollo en **oleadas** (Plan Maestro §8; coordinación en
[`planificacion/oleada-1.md`](planificacion/oleada-1.md)). Cada pieza se
integra en `main` por PR, con CI en verde, revisión científica independiente
(subagente de solo lectura) y **aprobación expresa del profesor para
fusionar**. Fusionar no equivale a aprobar el contenido: el estado científico
y editorial de cada capítulo lo fija solo el profesor en
[`_versiones.yml`](_versiones.yml).

| Pieza | Estado en `main` | Estado científico y editorial |
|:--|:--|:--|
| Infraestructura (Fase 1): extensión `_extensions/fim/`, temas, pruebas y CI | Integrada | — |
| **F01** · Elasticidad y Mecánica del Medio Continuo, con E01 y el interactivo P01 | Integrado (PR #9) tras dos revisiones científicas | `borrador-ia` (v0.1) |
| F00 · Preparación autónoma | En PR, pendiente de revisión | `borrador-ia` (v0.1) |
| F02–F05 | Sin desarrollar | — |
| **`FIM.jl`** (Julia): escritor de referencias JSON (N0), barra y viga-pórtico 2D, transformación, topología, ensamblaje, resolución con detección de mecanismos y esfuerzos (N1), tensiones, deformaciones y constitutivas (N1b) | Integrado; 607 pruebas | Revisión científica independiente sin hallazgos críticos abiertos |
| Benchmarks | B-02 y B-13 (brazo con tirante, de extremo a extremo) en `main`; B-01, B-03, B-04, B-06 y B-08 en PR (N2a) | Ver [`planificacion/benchmarks.md`](planificacion/benchmarks.md) |

Los resultados que cita el libro salen de `data/referencia/*.json`, generados
por `code/julia/referencia/` con `FIM.jl` (ADR-002); la CI comprueba que se
regeneran idénticos.

## Objetivo

Nivelación en mecánica estructural computacional para alumnado procedente,
sobre todo, de Electricidad y Electrónica, que ya ha cursado Elasticidad y
Resistencia de Materiales I. Aporta lo esencial de ERM-II y de Cálculo y
Diseño de Estructuras para llegar a **Cálculo Avanzado de Estructuras**,
centrada en el Método de los Elementos Finitos.

Un único libro Quarto, cinco sesiones presenciales de cuatro horas (descansos
incluidos) y un **ejercicio vertebrador**: el soporte estructural de un
colector cilindroparabólico inspirado en la planta termosolar La Africana.

| Unidad | Ámbito | Paso del ejercicio |
|:--|:--|:--|
| F00 | Clase de arranque y preparación | E00 · Geometría y datos |
| F01 | Elasticidad y Mecánica del Medio Continuo | E01 · Material |
| F02 | Modelos estructurales y métodos energéticos | E02 · Brazo aislado |
| F03 | Hiperestaticidad, flexibilidad y equilibrio | E03 · Brazo reforzado |
| F04 | Método directo de rigidez | E04 · Estructura transversal |
| F05 | Introducción al MEF | E05 · Análisis, verificación e informe |

Cada unidad F0N corresponde a la Sesión N; F00 es la «Sesión 0», con una
clase de arranque de 2 h y preparación autónoma. Las secciones E00–E05 se
elaboran y se defienden en grupo. Las dedicaciones son orientativas.

## Documentación del proyecto

- [`AGENTS.md`](AGENTS.md): instrucciones permanentes canónicas para
  asistentes (Claude Code, Codex…). [`CLAUDE.md`](CLAUDE.md) lo importa.
- [`planificacion/`](planificacion/plan-maestro.md): Plan Maestro, decisiones
  de arquitectura (ADR), correspondencia curricular, especificación del
  colector, benchmarks, estudio de CALFEM, inventario de reutilización,
  fuentes, formalizaciones en Lean y registro de procedencia.
  **No se publica en el sitio web, pero es visible en este repositorio.**
- `privado/`: guías docentes y material de terceros. No se versiona ni se
  renderiza; el comprobador falla si aparece en el sitio.

## Estructura actual

```text
fim/
├── .github/workflows/
│   ├── pruebas.yml                 # pruebas en cada push (sin despliegue)
│   └── publish.yml                 # publicación manual en Pages (ENABLE_PAGES)
├── AGENTS.md · CLAUDE.md · README.md · LICENSE · LICENSE-CONTENIDO · CITATION.cff
├── _quarto.yml · _quarto-pruebas.yml · _versiones.yml · index.qmd   # portada y estado de capítulos
├── _extensions/fim/                # cajas, código, ejercicios, cifras, estado, fotos
├── assets/{css,js,figures}/        # estilos (temas claro/oscuro) y módulos JS con tests
├── data/fotos.yml                  # catálogo público de fotos (sin imágenes)
├── temario.toml                    # sesiones de 240 min y 30 h autónomas
├── plantillas/_capitulo.qmd        # plantilla de 10 apartados (no se publica)
├── chapters/f01-elasticidad/       # F01 (borrador-ia); f00 y f02…f05 reservados
├── code/julia/FIM.jl/              # biblioteca docente en Julia (src/, test/, analiticas/, ejemplos/)
├── code/julia/referencia/          # generadores de los JSON de referencia
├── data/referencia/                # resultados de referencia (b13.json, f01.json…)
├── pruebas/                        # páginas del perfil de pruebas (no se publican)
├── proyecto/plantilla-informe.qmd  # plantilla del informe E00–E05 (fuera del libro por ahora)
├── planificacion/                  # Plan Maestro, ADR, informes (no se publica)
├── practicas/ · ejercicios/ · interactive/ · references/   # reservadas
├── scripts/                        # comprobaciones, fotos, temario, navegador
└── tests/                          # pruebas de infraestructura
```

Las carpetas reservadas se conservan con `.gitkeep`; cada capítulo entra en
`book.chapters` solo cuando existe y se ha autorizado su fusión. Las
salidas `_book/` y `_book-pruebas/` no se versionan.

## Requisitos

- **Construir:** Quarto 1.10.x.
- **Controles:** Python 3.11 o posterior y Node.js 22 o posterior, ambos solo
  con su biblioteca estándar (sin paquetes de pip ni de npm).
- **Revisión en navegador:** Chrome o Chromium.
- **Fotos locales:** derivarlas requiere macOS (`sips`).
- **Julia ≥ 1.10** (la CI usa 1.10 y 1.12.3). `FIM.jl` solo depende de la
  biblioteca estándar (`LinearAlgebra`, `SHA`; `Test` y `Random` para las
  pruebas), con `Manifest.toml` versionado.

## Desarrollo local

```sh
git clone https://github.com/me1catrr/fim.git ~/Proyectos/fim
cd ~/Proyectos/fim
quarto preview
```

Si ya existe la carpeta, inspeccionarla antes de clonar; no sobrescribirla.
Para validar desde la raíz:

```sh
python3 -m unittest discover -s tests -v
npm test
python3 scripts/comprobar_temario.py
python3 scripts/comprobar_microevaluacion.py
julia --project=code/julia/FIM.jl -e 'using Pkg; Pkg.test()'
julia --project=code/julia/FIM.jl code/julia/FIM.jl/scripts/comprobar_referencias.jl
quarto render && python3 scripts/check_site.py
quarto render --profile pruebas && python3 scripts/check_site.py _book-pruebas
node scripts/revisar_componentes.mjs
```

El contrato de los componentes (cajas, código, ejercicios, cifras, estado y
fotos) está en [`_extensions/fim/README.md`](_extensions/fim/README.md).

El comprobador revisa idioma, título, viewport, contenido principal, textos
alternativos, recursos locales, enlaces internos con fragmentos y la
ausencia de `privado/` y `planificacion/` en el sitio. No accede a webs
externas ni ejecuta JavaScript; no sustituye la revisión visual, de teclado y
de consola del navegador.

`execute.enabled: false` impide ejecutar código durante el render: las cifras
del libro proceden de resultados de referencia generados y probados en Julia
(ver `planificacion/adr/002-resultados-json-sin-ejecucion.md`). El código que
se muestra en el libro sale de ficheros probados.

## Reutilización

FIM reutiliza infraestructura de
[resistencia](https://github.com/me1catrr/resistencia) y
[resonancia](https://github.com/me1catrr/resonancia) (y, como referencia,
[juliado](https://github.com/me1catrr/juliado),
[claudedo](https://github.com/me1catrr/claudedo) y
[leanlab](https://github.com/me1catrr/leanlab)), registrando la procedencia
de cada componente en
[`planificacion/procedencia.md`](planificacion/procedencia.md) (repositorio,
commit, archivo, licencia y cambios). FIM es autónomo: no depende de esos
repositorios en tiempo de construcción ni de ejecución.

## Publicación en GitHub Pages

Activada el 2026-11-28 por autorización expresa del profesor:
<https://me1catrr.github.io/fim/>.

- **Configuración:** Pages con origen GitHub Actions y la variable de
  repositorio `ENABLE_PAGES = true`.
- **Funcionamiento:** `.github/workflows/publish.yml` solo admite ejecución
  manual (`workflow_dispatch`) desde `main`. No hay disparador por push ni
  por pull request. Antes de desplegar repite la batería (Python, JS,
  temario, microevaluación, navegador) y valida el sitio con `check_site.py`.
- **Qué no se publica:**
  - las fotografías de La Africana (se muestra su alternativa textual);
  - `planificacion/`;
  - `privado/`.
- **Publicar una versión nueva:** Actions → «Publicar libro en GitHub Pages»
  → Run workflow, desde `main`.
- **Dejar de publicar:** poner `ENABLE_PAGES` a `false`. Esto no retira el
  sitio ya publicado; para eso hay que desactivar Pages en Settings → Pages.

## Licencias

- Código propio: licencia MIT ([`LICENSE`](LICENSE)).
- Contenido docente original (textos, ejercicios y figuras): CC BY-SA 4.0
  ([`LICENSE-CONTENIDO`](LICENSE-CONTENIDO)).
- Para citar el material: [`CITATION.cff`](CITATION.cff).

Los recursos de terceros conservan su propia licencia, indicada en su pie o
en `planificacion/procedencia.md`. Las fotografías propias de La Africana no
están en el repositorio ni se redistribuyen.
