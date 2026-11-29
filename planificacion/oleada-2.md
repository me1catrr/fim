# Oleada 2 · F04, F03 y F02 en paralelo; F05 en preparación

Documento **único** de coordinación de la oleada 2. Lo actualiza solo la
sesión coordinadora. Remite a las fuentes de verdad y no las duplica. Las
normas comunes, la propiedad de ficheros y las directivas de la oleada 1
([oleada-1.md](oleada-1.md) §1–§2) siguen vigentes.

- **Autorización:** plan operativo aprobado por el profesor el 2026-11-28.
- **Sin cambios** en la secuencia docente F00→F05, las 20 h presenciales y
  las 30 h autónomas (`temario.toml`), ni en las decisiones del Plan Maestro.
- **Integración:** rama → PR → CI → revisión científica independiente →
  revisión docente → `main`, que está protegida (PR y CI obligatorios).
- **Prohibido:** fusionar sin aprobación expresa del profesor.

## 1. Estado de partida (comprobado el 2026-11-28)

- **`FIM.jl` en `main`:**
  - elementos barra, viga-pórtico y muelle;
  - transformaciones, numeración, ensamblaje y resolución con diagnóstico de
    mecanismos;
  - esfuerzos (ADR-010) y cargas nodales equivalentes;
  - tensiones y constitutivas;
  - escritor de referencias.
- **Benchmarks:**
  - en `main`: B-01 a B-06 y B-08 a B-13;
  - en PR: B-14 y B-21 a B-23 (#18);
  - datos de CALFEM para B-07 y B-24 en el #26.
- **No existe todavía:**
  - `geometria_colector`;
  - propiedades de secciones;
  - masas y centro de gravedad;
  - funciones de forma e integración de Gauss;
  - B-15 a B-17, B-19 y B-20.
- **Capítulos:**
  - F01 está en `main`, en `borrador-ia`;
  - F00 está en el PR #7, pendiente de la revisión didáctica.

## 2. Líneas y dependencias

| Línea | Rama | Empieza ya | Bloqueado hasta |
|:--|:--|:--|:--|
| **F04 · Método directo de rigidez** (prioridad) | `feat/f04-rigidez` | Capítulo completo con la API real; contraste con CALFEM (B-07 y B-24) | El modelo E04 del colector completo necesita `geometria_colector` (N3). Mientras tanto, se trabaja en forma simbólica o con geometría sintética declarada |
| **F03 · Hiperestaticidad y flexibilidad** | `feat/f03-flexibilidad` | Capítulo completo; E03 sobre B-13 ya verificado; puente flexibilidad–rigidez | — |
| **F02 · Modelos estructurales y métodos energéticos** | `feat/f02-energia` | Teoría, métodos energéticos y comparación de métodos | Los números de E02 y de las tareas 3 y 4 de E00 necesitan N3 y datos de perfiles con fuente verificada. Hasta entonces, en forma simbólica |
| **F05 · Preparación** | `prep/f05-guion` | Guion conceptual, criterios de E05, figuras previstas y dependencias (`chapters/f05-proyecto/guion.md`, que no se publica) | El desarrollo completo espera a F02–F04 y a N4 |
| **Núcleo** (sesión existente) | Una por hito | N2c (#18) → N2d (B-07 y B-24 con los datos del #26) → **N3**: `geometria_colector`, propiedades de secciones, masas y centro de gravedad, empezando por un registro D-xx de catálogo de perfiles verificado | — |
| **Núcleo · N4** (integración numérica y convergencia) | Propia, desde `main` | **Autorizado por el profesor (2026-11-29).** Contrato en `contrato-n4.md`: Gauss–Legendre, funciones de forma, K̄ y f̄ integrados (con sección y carga variables), energía y pendiente de convergencia; benchmarks G-1 a G-3, B-17, B-26 (barra de sección variable) y B-27 (voladizo de canto variable, sujeto a la decisión D2 de F05; parámetros SIN) | — (no autoriza el desarrollo completo de F05 ni su publicación) |
| **Visual** (sesión existente) | — | Peticiones de símbolos y patrones de las tres líneas | — |

## 3. Propiedad de ficheros

| Propietario | Escribe en |
|:--|:--|
| F04 | `chapters/f04-rigidez/**`, `code/julia/referencia/generar_f04.jl`, `data/referencia/f04.json`, `assets/figures/tikz/f04-*`, `assets/js/f04-*.js` y `assets/js/f04-*.test.js` (módulos nuevos de sus interactivos) |
| F03 | `chapters/f03-flexibilidad/**`, `code/julia/referencia/generar_f03.jl`, `data/referencia/f03.json`, `assets/figures/tikz/f03-*`, `assets/js/f03-*.js` y `assets/js/f03-*.test.js` (módulos nuevos de sus interactivos) |
| F02 | `chapters/f02-resistencia-energia/**`, `code/julia/referencia/generar_f02.jl`, `data/referencia/f02.json`, `assets/figures/tikz/f02-*`, `assets/js/f02-*.js` y `assets/js/f02-*.test.js` (módulos nuevos de sus interactivos) |
| F05 (preparación) | `chapters/f05-proyecto/guion.md` |
| Núcleo | `code/julia/FIM.jl/**`, `code/julia/referencia/generar_b*.jl`, `generar_d*.jl` y `generar_colector.jl`, `data/referencia/b*.json`, `d*.json` y `colector.json` |
| Coordinadora | Lo indicado en `oleada-1.md` §2 |

- **`FIM.jl` y la API:** las líneas de capítulo **proponen** a Núcleo, nunca
  escriben.
- **Símbolos y componentes comunes:** se proponen a la Visual.
- **Índice:** cada capítulo añade una sola línea en `book.chapters`, dentro
  de su parte del libro.
- **Al terminar:** los ficheros `tikz/sellos.json` y `procedencia.md` se
  integran como en la oleada 1.

## 4. Calidad exigida (como F01)

- **Estructura:** plantilla de 10 apartados y una sesión de 240 min según
  `temario.toml`.
- **Microevaluación** en cada subsección conceptual, comprobada con
  `scripts/comprobar_microevaluacion.py`.
- **Máxima densidad gráfica** (ADR-014), medida con
  `scripts/comprobar_figuras.py`.
- **Historia** con fuentes verificadas, registradas en
  `fuentes-historia-datos.md`.
- **Julia** con la API real; cifras solo desde el JSON (ADR-002); ADR-010 y
  ADR-012.
- **Conexión explícita con el MEF.** Capítulos utilizables dentro de su
  tiempo, no tratados extensos.
- **Cada PR entrega:**
  - resumen académico y ficheros cambiados;
  - pruebas y estado de los benchmarks;
  - capturas a 375 px y en escritorio;
  - limitaciones;
  - estado científico separado del técnico.
- **Antes de presentar un capítulo al profesor:** verificador técnico y
  revisor científico independiente (la coordinadora).

## 5. Orden de integración y revisiones docentes

**Paso previo:** vaciar la cola de la oleada 1 (#18, #20, #24, #27, #26,
#25, #21, #23, #28 y #7).

| Orden | Hito | Revisión del profesor |
|:--|:--|:--|
| 1 | F04 | Científica y didáctica |
| 2 | N3 (`geometria_colector`, secciones, masas) | Ligera |
| 3 | F02 con los números de E02 y E00 | Científica y didáctica |
| 4 | F03 | Científica y didáctica |
| 5 | N4 (funciones de forma, Gauss, convergencia) | Ligera |
| 6 | F05 completo | Científica y didáctica |

Nunca hay más de un capítulo esperando la revisión científica del profesor.

## 6. Tablero

| Línea | Rama | Estado | Siguiente acción |
|:--|:--|:--|:--|
| F04 | `feat/f04-rigidez` | Sesión lanzada | Capítulo y laboratorio |
| F03 | `feat/f03-flexibilidad` | Sesión lanzada | Capítulo y laboratorio |
| F02 | `feat/f02-energia` | Sesión lanzada | Teoría y métodos; E02 en forma simbólica hasta N3 |
| F05 | `prep/f05-guion` | Sesión lanzada (preparación) | Guion y dependencias |
| Núcleo | `feat/nucleo-fimjl-n2c` | N2c en el #18 | N2d y después N3 |
