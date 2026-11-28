# Oleada 1 · Núcleo `FIM.jl` + F01 + F00

Documento **único** de coordinación de la oleada 1. Lo actualiza solo la
sesión coordinadora. Remite a las fuentes de verdad y no las duplica.

- **Autorización:** decisión del profesor del 2026-11-28 (Plan Maestro §8,
  «Excepción documentada»).
- **Integración:** rama → PR → CI → revisión docente → `main`.
- **Prohibido:** fusionar sin aprobación expresa del profesor, hacer push
  directo a `main`, activar Pages o modificar los repositorios de origen.

## 1. Normas comunes a las tres líneas

- **Obligatorias:**
  - ADR-002 (cifras desde JSON generado en Julia);
  - ADR-007 (clases de dato);
  - ADR-010 (signos);
  - ADR-011 (nombres);
  - ADR-012 (sistemas de referencia);
  - `AGENTS.md`.
- **Directrices pedagógica y editorial** (Plan Maestro §2, criterios 11 y
  12):
  - microevaluación formativa integrada;
  - fichas de historia, ciencia e ingeniería.
- **Componentes:** solo los de `_extensions/fim/` (contrato en
  `_extensions/fim/README.md`). No se crean componentes paralelos.
- **Ficheros compartidos:** **proponer, no escribir.** Las necesidades
  sobre ficheros de otro propietario se describen en el PR.
- **Revisión antes de cada PR:**
  - ejecutar el subagente `verificador-tecnico` (batería completa);
  - la coordinadora añade el informe del subagente `revisor-cientifico`
    (solo lectura).
- **Cada PR declara** su cobertura real, las pruebas pendientes (una
  prueba pendiente no es una prueba fallida) y el estado científico
  (`borrador-ia` mientras no lo cambie el profesor).
- **Fuera de alcance:** `privado/`, que no existe en los worktrees y no se
  usa.

## 2. Propietarios de los ficheros

Cada fichero tiene un único escritor.

| Propietario | Escribe en |
|:--|:--|
| Coordinadora | `_quarto.yml`, `_versiones.yml`, `temario.toml`, `_extensions/fim/`, `assets/css/`, `AGENTS.md`, `README.md`, `planificacion/` (salvo `fichas/b13.md`), `.github/workflows/publish.yml`, `.claude/agents/` |
| Núcleo (**único escritor de `FIM.jl` y de su API**) | `code/julia/FIM.jl/**`, `code/julia/referencia/generar_b*.jl`, `data/referencia/b*.json`, el trabajo Julia de `.github/workflows/pruebas.yml`, `planificacion/fichas/b13.md` |
| F01 | `chapters/f01-elasticidad/**`; propuesta en `code/julia/propuestas/f01/` (no toca `FIM.jl`); `code/julia/referencia/generar_f01.jl`; `data/referencia/f01.json`; `assets/js/tensiones*.js` y sus tests |
| F00 | `chapters/f00-preparacion/**`, `code/julia/f00/**` (con `test/runtests.jl`) |

**Excepción controlada:** cada línea de capítulo puede añadir **una sola
línea** con su capítulo en `book.chapters` (`_quarto.yml`). La coordinadora
resuelve ese conflicto al integrar.

**Excepción controlada de regeneración** (decisión de la coordinadora del
2026-11-28, a raíz de la revisión de N0):

- **Obligación:** todo PR de Núcleo que cambie `FIM.jl/src` o
  `Manifest.toml` regenera en el mismo PR todos los `data/referencia/*.json`
  afectados, también los de otras líneas, para que `main` no quede con la
  comprobación de reproducibilidad en rojo.
- **Límites:** Núcleo solo ejecuta los generadores ajenos; no edita
  generadores, capítulos ni bancos de otras líneas.
- **Cómo se declara en el PR:**
  - cada JSON ajeno regenerado y su diferencia;
  - si solo cambian metadatos o huellas, basta con avisar a la línea
    propietaria;
  - un **cambio numérico por encima de la tolerancia de reproducibilidad**
    es un cambio científico: requiere la aprobación del profesor y aviso a
    la línea afectada.

## 3. Contrato · Núcleo (`feat/nucleo-fimjl`)

- **Fuentes de verdad:**
  - ADR-009, 010, 011 y 012;
  - [estudio de CALFEM](estudio-calfem-y-referencias.md) §4: firmas
    `rigidez_barra2d`, `rigidez_viga2d`, `transformacion_barra2d`,
    `numerar_gdl`, `ensamblar!`, `resolver`, `extraer_desplazamientos`,
    `esfuerzos_barra2d` y `esfuerzos_viga2d`;
  - [benchmarks](benchmarks.md);
  - [derivación de B-13](derivaciones/b13-brazo-tirante.md);
  - [especificación](especificacion-colector.md) §3.
- **Reutilizar:**
  - el escritor JSON y los metadatos `convenciones` de
    `resistencia/scripts/generar_referencia_e01.jl` (adaptado y registrado
    en `procedencia.md`);
  - la verificación de ADR-012 (§4 del ADR), que pasa a tests.
- **Hitos:** separados, cada uno con su PR.
  - **N0 · Esqueleto:**
    - `code/julia/FIM.jl` (`Project.toml` y `Manifest.toml`, solo stdlib,
      Julia ≥ 1.10, SI);
    - `src/referencia.jl` (`escribir_referencia`, que añade unidades SI,
      convenios de ADR-010 y ADR-012, versiones de Julia y de `FIM.jl`, la
      huella SHA-256 del generador y del código de `FIM.jl` y la fecha
      declarada por el generador). **Sin commit**: el JSON no puede contener
      el identificador del commit que lo incluye; se obtiene con `git log`
      del propio JSON. Desviación **aceptada por el profesor el
      2026-11-28**, al aprobar la fusión de N0;
    - `test/runtests.jl`;
    - trabajo Julia en `pruebas.yml`: `Pkg.test`, cada
      `code/julia/*/test/runtests.jl` y comprobación de reproducibilidad.
      Regenerar `data/referencia/*.json` da los mismos bytes en la misma
      plataforma y, entre plataformas, solo diferencias de redondeo dentro
      de una **tolerancia de reproducibilidad** justificada, distinta de la
      tolerancia de verificación científica (`benchmarks.md`).
    - **Se acepta si:**
      - `Pkg.test` y la CI pasan;
      - `escribir_referencia` está probado;
      - el JSON es reproducible.
  - **N1 · Recorrido vertical:**
    - barra y viga-pórtico 2D (convenio de CALFEM y ADR-010);
    - transformación;
    - numeración de grados de libertad y topología;
    - `ensamblar!`;
    - `resolver` por partición, sin inversas, que comprueba antes simetría,
      grados de libertad sin rigidez y rango, y explica el mecanismo;
    - esfuerzos;
    - **caso de extremo a extremo B-13** (`generar_b13.jl` → `b13.json`);
    - **ficha científica** `fichas/b13.md`: modelo, hipótesis, solución
      analítica, solución matricial, unidades, residuos, concordancia y
      tolerancias.
    - **Se acepta si:**
      - la solución analítica es **independiente del motor** y se cumple
        dentro de tolerancias **justificadas** (|a − b| ≤ atol + rtol·|b|;
        atol escalada a la magnitud evaluada, rtol según el
        condicionamiento estimado de K reducida; **no se usa 1e-12 de forma
        general**);
      - equilibrio, compatibilidad, energía (½uᵀKu = ½fᵀu), contorno y
        signos verificados;
      - K simétrica y semidefinida, con 3 modos rígidos en 2D si está libre;
      - el mecanismo con k_φ = 0 se detecta con un mensaje razonado;
      - docstrings con hipótesis, ejes, signos, unidades y dimensiones.
  - **N1b · Tensiones:** integra en `src/tensiones.jl` la propuesta
    verificada de F01 (nombres de ADR-011, SI y ADR-010). Se acepta con los
    tests de la propuesta más los de signos y unidades.
  - **N2 · Cobertura:** B-01…B-12, B-14 y B-21…B-24. Entregas
    incrementales que declaran la cobertura conseguida.
- **No hace:** capítulos, interactivos ni cambios en ADR o componentes
  globales.

## 4. Contrato · F01 (`feat/f01-elasticidad`) · capítulo de referencia

- **Fuentes de verdad:**
  - `plantillas/_capitulo.qmd`;
  - Plan Maestro §1 y §2 (criterios 1–12);
  - `temario.toml` (sesión F01, 3 h 30 min después);
  - [correspondencia curricular](correspondencia-curricular.md): ERM-II
    T3–T4; T1–T2 son previos;
  - especificación §5;
  - ADR-007, 010 y 012.
- **Contenido:**
  - cinemática y tensor de deformaciones;
  - constitutivas (Lamé y `matriz_constitutiva`);
  - equilibrio, contorno esencial y natural;
  - tensión y deformación plana;
  - E01 «Materiales y comportamiento elástico» del colector;
  - Mohr y la tensión 3D solo como verificación, porque son previos del
    Bloque II.
- **Julia:**
  - propuesta autónoma en `code/julia/propuestas/f01/`, que adapta
    `Resistencia.Tensiones` (MPa·mm) a SI, con deformaciones,
    `matriz_constitutiva`, tests y procedencia;
  - la integra Núcleo (N1b);
  - después F01 genera `f01.json` y muestra el código contra la API
    integrada;
  - la carpeta de la propuesta se retira cuando su contenido ya esté en
    `FIM.jl`.
- **P01 (tensor y círculos de Mohr):**
  - **primero** se comprueba, con una página mínima en el perfil de pruebas
    (propuesta a la coordinadora), que OJS funciona con
    `execute.enabled: false`;
  - si no funciona, un componente JS puro (`assets/js/tensiones.js`),
    contrastado con `f01.json` por un test de Node;
  - predecir → experimentar → interpretar (`desbloquea=`) y alternativa sin
    JavaScript.
- **Microevaluación (capítulo patrón):**
  - tabla de distribución en el PR con sección, actividad, tipo, minutos y
    bloque de `temario.toml`;
  - suma dentro de los 240 min;
  - autoevaluación final de 8–10 min;
  - banco `preguntas.yml` con diagnósticos (unidades, signo, ν/E
    intercambiados, tensión frente a deformación plana).
  - Los datos del ejemplo del profesor (500 με, E = 200 GPa) se declaran
    sintéticos o se sustituyen por el acero de la especificación.
- **Historia:**
  - ficha `historia` sobre Robert Hooke (H-02);
  - actividad sobre las hipótesis que hacen falta para pasar de 1D a 3D;
  - segunda ficha opcional (Saint-Venant) con fuente nueva verificada;
  - sin minutos añadidos.
- **Se acepta si:**
  - cumple los criterios 1–12 del Plan Maestro §2;
  - la sesión suma 240 min;
  - render, `check_site`, `comprobar_microevaluacion.py` y navegador (con
    el interactivo) en verde;
  - el revisor científico no deja hallazgos críticos abiertos.

## 5. Contrato · F00 (`feat/f00-preparacion`)

- **Fuentes de verdad:**
  - `temario.toml` F00, 3 h: diagnóstico 20 min, recuperación 60, entorno
    40, primer ejercicio 40, introducción y tipologías 20;
  - correspondencia (previos de ERM-I y álgebra matricial);
  - especificación §3.4 y §4;
  - `data/fotos.yml`.
- **Contenido:**
  - diagnóstico con retroalimentación que dirige a la recuperación;
  - **enlaces**, sin copiar, a resistencia, JuliaDo (J1.1 y J3.3) y
    ClaudeDo (C2–C5), comprobando que cada URL publicada existe;
  - entorno con Julia, VS Code y Claude Code, con una vía sin IA de pago;
  - primer ejercicio Julia probado;
  - colector y enunciado de E00 **sin cifras tecleadas a mano**:
    `geometria_colector` llegará del núcleo o queda como pendiente;
  - E00 en F00 solo en forma simbólica; las tareas 3 y 4 pasan a F02
    (Plan Maestro §3, ajuste del 2026-11-28).
- **Se acepta si:**
  - cumple los criterios aplicables del Plan Maestro §2;
  - las 3 h están justificadas;
  - render, `check_site`, microevaluación y navegador en verde;
  - el revisor no deja hallazgos críticos.

## 6. Hitos (entregas escalonadas)

Nunca hay más de un capítulo esperando la revisión científica del profesor.

| Orden | Hito | Revisión docente |
|:--|:--|:--|
| 1 | C0 (esta preparación): diff → aprobación expresa → fusión | Expresa |
| 2 | N0 | Ligera |
| 3 | N1 + B-13 + ficha científica | Científica |
| 3b | N1b | Ligera |
| 4 | F01 completo | Científica y didáctica (primera revisión de capítulo) |
| 5 | N2 | Ligera |
| 6 | F00 completo | Didáctica, después de cerrar la de F01 |
| 7 | Puerta de calidad para la oleada 2 (F04) | API estable, benchmarks en verde, F01 aceptado |

## 7. Tablero

| Línea | Rama | Estado | Pruebas | Estado científico | Bloqueos | Siguiente acción |
|:--|:--|:--|:--|:--|:--|:--|
| Coordinación | `coord/oleada-1-integracion-n1` | C0 (#1) y ajustes de N0/N1 (#5, `a243905`) fusionados. ADR-013 (CDN) y tablero en PR propio | CI | — | — | Aprobación del profesor |
| Núcleo · N0 | PR #2 | **Fusionado** (`85afbf9`) con aprobación del profesor | CI verde | — | — | — |
| Núcleo · N1 + B-13 | PR #4 | **Fusionado** (`262834e`) con aprobación del profesor. Dos revisiones científicas sin críticos; H1–H20 cerrados | CI verde; 354 tests | Revisado por el profesor antes de fusionar | — | — |
| Núcleo · N1b | PR #6 | **Fusionado** (`d174a3f`) con aprobación del profesor. H-01–H-12 cerrados (H-10: R-16) | CI verde; 607 tests | Revisión ligera | — | — |
| Núcleo · N2 | Rama nueva desde `main` | Sin empezar | — | — | — | B-01 (test de F01) y cobertura B-02…B-24 |
| F01 · propuesta | PR #3 | Integrada en N1b; obsoleta | — | — | — | Cerrar sin fusionar |
| F01 | `claude/f01-elasticidad-ac27e8` (sin publicar) | Capítulo escrito. Revisión científica de la coordinadora: sin críticos, 5 importantes, corregidos salvo H-01 | Batería local en verde | `borrador-ia` | — | H-01 (`using FIM`), PR en borrador, revisión docente |
| F00 | `feat/f00-preparacion` (PR #7, borrador) | Entregado | CI | `borrador-ia` | Revisión de F01 | Revisor científico tras cerrar F01 |
