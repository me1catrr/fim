# FIM · Fundamentos de Ingeniería Mecánica

**Bloque III: Fundamentos de Ingeniería Estructural**
*Del sólido deformable al Método de los Elementos Finitos*

Máster Universitario en Ingeniería Industrial · Universidad de Córdoba.
Profesor: Rafael Castro Triguero.

Repositorio público: <https://github.com/me1catrr/fim>.
**GitHub Pages no está activado.** La planificación conceptual está cerrada
(Plan Maestro v3) y la **Fase 1 (infraestructura)** está implementada y
pendiente de revisión: componentes comunes, pruebas y CI. Todavía no hay
capítulos, laboratorios ni código científico. No sustituye a la guía docente
oficial.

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
| F00 | Preparación autónoma | E00 · Geometría y datos |
| F01 | Elasticidad y Mecánica del Medio Continuo | E01 · Material |
| F02 | Modelos estructurales y métodos energéticos | E02 · Brazo aislado |
| F03 | Hiperestaticidad, flexibilidad y equilibrio | E03 · Brazo reforzado |
| F04 | Método directo de rigidez | E04 · Estructura transversal |
| F05 | Introducción al MEF | E05 · Análisis, verificación e informe (en grupo) |

La asociación con las sesiones 1–5 y las dedicaciones son provisionales.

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
│   └── publish.yml                 # publicación manual y bloqueada (ENABLE_PAGES)
├── AGENTS.md · CLAUDE.md · README.md · LICENSE · LICENSE-CONTENIDO · CITATION.cff
├── _quarto.yml · _quarto-pruebas.yml · index.qmd   # index.qmd: única página del libro
├── _extensions/fim/                # cajas, código, ejercicios, cifras, estado, fotos
├── assets/{css,js,figures}/        # estilos (temas claro/oscuro) y módulos JS con tests
├── data/fotos.yml                  # catálogo público de fotos (sin imágenes)
├── temario.toml                    # sesiones de 240 min y 30 h autónomas
├── plantillas/_capitulo.qmd        # plantilla de 10 apartados (no se publica)
├── pruebas/                        # página de componentes del perfil de pruebas
├── planificacion/                  # Plan Maestro, ADR, informes (no se publica)
├── chapters/f00…f05/ · practicas/ · ejercicios/ · interactive/ · references/ · code/
├── scripts/                        # comprobaciones, fotos, temario, navegador
└── tests/                          # pruebas de infraestructura
```

Las carpetas reservadas se conservan con `.gitkeep`; los capítulos se
añadirán a `book.chapters` solo cuando existan y estén autorizados. Las
salidas `_book/` y `_book-pruebas/` no se versionan.

## Requisitos

- **Construir:** Quarto 1.10.x.
- **Controles:** Python 3.11 o posterior y Node.js 22 o posterior, ambos solo
  con su biblioteca estándar (sin paquetes de pip ni de npm).
- **Revisión en navegador:** Chrome o Chromium.
- **Fotos locales:** derivarlas requiere macOS (`sips`).
- **Julia** será el lenguaje científico principal y llegará con `FIM.jl`.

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
del libro procederán de resultados de referencia generados y probados en Julia
(ver `planificacion/adr/002-resultados-json-sin-ejecucion.md`).

## Reutilización

FIM reutilizará infraestructura de
[resistencia](https://github.com/me1catrr/resistencia) y
[resonancia](https://github.com/me1catrr/resonancia) (y, como referencia,
[juliado](https://github.com/me1catrr/juliado),
[claudedo](https://github.com/me1catrr/claudedo) y
[leanlab](https://github.com/me1catrr/leanlab)), registrando la procedencia
de cada componente. Todavía no se ha copiado nada y FIM no depende de esos
repositorios.

## Publicación futura: desactivada

`.github/workflows/publish.yml` contiene el workflow de publicación,
**bloqueado por condición**: solo admite ejecución manual
(`workflow_dispatch`), desde `main` y con la variable de repositorio
`ENABLE_PAGES` igual a `true`. Si la variable no existe o tiene otro valor,
ambos trabajos se omiten. No hay disparador por push ni por pull request. No
se ha habilitado la variable. Con autorización expresa, habrá que:

1. Revisar materiales, permisos y licencias antes de publicar el HTML.
2. Revisar el workflow y configurar Pages con origen GitHub Actions.
3. Crear la variable de repositorio `ENABLE_PAGES` con valor `true` en
   Settings → Secrets and variables → Actions → Variables.
4. Lanzar manualmente el workflow desde `main` y revisar el sitio resultante.

Para volver a bloquear futuras publicaciones, eliminar la variable o cambiarla
a `false`; esto no retira un sitio que ya se haya publicado.

## Licencias

- Código propio: licencia MIT ([`LICENSE`](LICENSE)).
- Contenido docente original (textos, ejercicios y figuras): CC BY-SA 4.0
  ([`LICENSE-CONTENIDO`](LICENSE-CONTENIDO)).
- Para citar el material: [`CITATION.cff`](CITATION.cff).

Los recursos de terceros conservan su propia licencia, indicada en su pie o
en `planificacion/procedencia.md`. Las fotografías propias de La Africana no
están en el repositorio ni se redistribuyen.
