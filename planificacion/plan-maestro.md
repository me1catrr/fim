# Plan Maestro FIM

**Fundamentos de Ingeniería Mecánica — Bloque III: Fundamentos de Ingeniería Estructural**
*(denominación de la guía oficial 655002, adoptada el 2026-11-28; antes «Bloque II · Mecánica de los Medios Continuos»)*
*Del sólido deformable al Método de los Elementos Finitos*

| Campo | Valor |
|:--|:--|
| Versión | v3 (definitiva; planificación conceptual cerrada) |
| Aprobación | Profesor responsable, 2026-11-27, con tres correcciones finales |
| Estado | Fase 0 documental en ejecución; fases posteriores requieren autorización expresa |
| Responsable | Rafael Castro Triguero (Universidad de Córdoba) |
| Visibilidad | Documento interno: no se publica en Pages, pero es visible en el repositorio público |

> **Un libro Quarto, cinco sesiones, un ejercicio industrial vertebrador y una progresión desde la Elasticidad hasta los Elementos Finitos.**
> Cinco acciones que se repiten durante todo el curso: **Comprender · Formular · Programar · Verificar · Aplicar.**

Documentos de desarrollo de este plan: [ADR](adr/), [correspondencia curricular](correspondencia-curricular.md),
[especificación del colector](especificacion-colector.md), [benchmarks](benchmarks.md),
[estudio de CALFEM y referencias](estudio-calfem-y-referencias.md),
[inventario de reutilización](inventario-reutilizacion.md),
[fuentes históricas y de datos](fuentes-historia-datos.md),
[formalizaciones en Lean](lean-formalizaciones.md), [procedencia](procedencia.md),
[convenio de signos](convenio-signos.md), [derivación de B-13](derivaciones/b13-brazo-tirante.md)
e [informe de cierre de la Fase 0](informe-cierre-fase0.md).

## Decisiones finales (corrección de la v3)

1. **El colector es el ejercicio vertebrador del curso**, no un proyecto complementario. Explicaciones, ejemplos resueltos, interactivos, programación en Julia y trabajo autónomo de cada capítulo contribuyen a resolver ese problema común. El código Julia es acumulativo: cada modelo reutiliza datos, funciones y resultados anteriores.
2. **Especificación común del colector antes de F04.** Aunque F04 sea el primer capítulo que se desarrolle, antes se fija la especificación documental del colector docente ([especificacion-colector.md](especificacion-colector.md)). Nunca se atribuyen al colector real dimensiones o propiedades no documentadas.
3. **Lean 4 + Mathlib** como profundización opcional integrada en los capítulos, con un catálogo documental de formalizaciones posibles ([lean-formalizaciones.md](lean-formalizaciones.md)). No se implementan teoremas en la Fase 0 y Lean no es obligatorio para el alumnado.

## Historial de versiones

| Versión | Contenido |
|:--|:--|
| v1 | Estructura técnica inicial: módulos F00–F05, plantilla única de sesión, prototipos, reutilización de resistencia y resonancia. |
| v2 | Itinerarios A/B/C, proyecto transversal desde F00, estudio de CALFEM, benchmarks, metodología de programación asistida, historia y datos, gobernanza con `AGENTS.md`. |
| v3 | Simplificación: la sesión de 240 min como unidad de diseño; capítulos en Antes · Durante · Después · Profundizar; sin marcas ni aplicaciones independientes; plantilla de capítulo y criterios de aceptación; carga autónoma estimada; tres correcciones finales. |

---

## Contexto

- **Destinatarios.** Asignatura de nivelación del Máster Universitario en Ingeniería Industrial (UCO). El alumnado procede sobre todo de grados de Electricidad y Electrónica y ya ha cursado **Elasticidad y Resistencia de Materiales I (280002)**.
- **Contenidos que hay que cubrir.** Lo esencial de **ERM-II (280003)** y de **Cálculo y Diseño de Estructuras (101251)**.
- **Destino.** **Cálculo Avanzado de Estructuras (655013)**, centrada en el MEF con MATLAB, cuyo fundamento explícito es el método directo de rigidez.
- **Solape con el Bloque II (Máquinas; «Bloque I» en versiones anteriores de este plan).** Ese bloque cubre tensión plana y tridimensional, Mohr, Hooke, tracción, flexión, torsión y seguridad; después da Tresca/von Mises, concentración de tensiones y fatiga. Se trata como conocimiento previo (F00 y «Antes de clase»), no se repite.
- **Principio rector.** El diseño parte de **la realidad de las cinco sesiones y del trabajo autónomo**, no de las posibilidades de la tecnología. El objetivo es un excelente libro docente Quarto, no una plataforma.
- **Fase actual.** Tras aprobar la v3 **solo se ejecuta la Fase 0 documental** (§9).

---

## 1. Estructura docente: un libro, seis unidades

| Unidad | Pregunta de la sesión | Durante la clase (4 h) | Trabajo posterior | Entregable | Profundizar |
|:--|:--|:--|:--|:--|:--|
| **F00** Preparación autónoma (3 h) | — | — | Diagnóstico 20 min · recuperación personalizada 60 · entorno Julia, VS Code y Claude Code 40 · primer ejercicio Julia 40 · introducción al proyecto, tipologías y E00 simbólico 20 | **E00** Geometría y datos, en forma simbólica (coordenadas, dimensiones, procedencia). Las tareas 3 y 4 se resuelven en F02 | — |
| **F01** Elasticidad y Mecánica del Medio Continuo | ¿Cómo describir matemáticamente la deformación de un sólido y relacionarla con su estado tensional? | Cinemática, tensor de deformaciones, constitutivas, equilibrio, contorno esencial y natural, tensión y deformación plana; Julia: tensores y autovalores | 3 h 30 min: problema de elasticidad; principales en Julia; comprobación constitutiva; test; sección E01 del informe | **E01** Materiales y comportamiento elástico | Positividad de la energía elástica (Lean 4) |
| **F02** Modelos estructurales y métodos energéticos | ¿Cómo calcular desplazamientos sin resolver todas las ecuaciones diferenciales? | Tipologías estructurales (celosías, vigas, pórticos y las del colector; programa oficial de FIM), barra y viga, elástica, energía, trabajos virtuales, fuerza unidad, Castigliano; comparación de métodos en un problema común | 4 h 30 min: flecha del brazo, analítica y en Julia; comparación de métodos energéticos; influencia de las dimensiones; gráficas; sección E02 | **E02** Brazo resistente aislado | Maxwell–Betti, Rayleigh–Ritz, Timoshenko |
| **F03** Hiperestaticidad, flexibilidad y equilibrio | ¿Qué ocurre cuando el equilibrio no basta? | Hiperestaticidad, compatibilidad, flexibilidad, matriz de flexibilidad, introducción al método de equilibrio | 4 h 30 min: hiperestática sencilla; compatibilidad en Julia; configuraciones de refuerzo y su comparación; sección E03 | **E03** Brazo reforzado con tirante | Apoyos elásticos, movimientos impuestos, efectos térmicos, reciprocidad (Lean) |
| **F04** Método directo de rigidez | ¿Cómo programar un ordenador para resolver una estructura de muchas barras? | GDL, matriz elemental, transformación local-global, ensamblaje, contorno, resolución, reacciones; metodología CALFEM adaptada a Julia | 6 h: completar las funciones Julia de clase; tests; costilla transversal; contraste con referencias independientes; sección E04 | **E04** Primer modelo matricial funcional | Matrices dispersas, propiedades de **K**, verificación formal del ensamblaje (Lean 4) |
| **F05** Introducción al MEF | ¿Cómo obtener **K** sin una expresión analítica previa? | Funciones de forma, aproximación de campos, formulación débil, matrices elementales, convergencia; aplicación al proyecto | 6 h: integración de Gauss–Legendre; análisis final del colector; cargas y orientaciones; comprobaciones; conclusiones; informe E05 | **E05** Informe final reproducible en Quarto | Hermite, CST, Ferrite.jl, Gridap.jl, Lean 4 |

- **Itinerarios A/B/C.** Se conservan como etiquetas de contenido dentro de cada capítulo, no como recorridos separados:
  - **A** = recuperación (Antes y F00);
  - **B** = esencial (Durante y Después);
  - **C** = profundizar (pandeo, deformaciones impuestas y térmicas, límites de la teoría de vigas, estabilidad).
- **Ajuste a las guías.** Los contenidos se contrastan en la Fase 0 con las guías de ERM-I, ERM-II, CDE y CAE (y la de FIM, para la carga oficial).

### Distribución presencial orientativa (min)

| Actividad | F01 | F02 | F03 | F04 | F05 | Total |
|:--|--:|--:|--:|--:|--:|--:|
| Activación de conocimientos previos | 15 | 10 | 10 | 10 | 10 | 55 |
| Teoría y formulación (pizarra) | 75 | 65 | 60 | 45 | 40 | 285 (4 h 45 min) |
| Problemas resueltos e interactivos | 50 | 65 | 65 | 45 | 40 | 265 (4 h 25 min) |
| Descanso | 20 | 20 | 20 | 20 | 20 | 100 |
| Programación Julia guiada | 60 | 60 | 65 | 100 | 100 | 385 (6 h 25 min) |
| Verificación, interpretación y presentación del trabajo posterior (defensa oral evaluable, ver §3) | 20 | 20 | 20 | 20 | 30 | 110 |
| **Total** | **240** | **240** | **240** | **240** | **240** | **1200 (20 h)** |

### Carga de trabajo del alumnado (confirmada por el profesor el 2026-11-28)

- **Presencial:** 20 h.
- **Autónoma: 30 h**, según la presencialidad del 40 % de la guía de FIM (655002). Se reparte así: F00 3 h + preparación 30 min × 5 (2 h 30 min) + trabajo posterior 3,5 + 4,5 + 4,5 + 6 + 6 = 24,5 h.
- **Total: 50 h** (2 ECTS).
- *Antes del 2026-11-28 la estimación era de ≈ 21,6 h autónomas. Las 8,4 h añadidas van al trabajo posterior (entregables E01–E05, que son instrumento de evaluación) y a la preparación previa; el núcleo presencial no cambia.*
- Las ampliaciones voluntarias no computan.

---

## 2. Plantilla de capítulo (idéntica en F01–F05)

Cabecera: *«F0x · Título — 4 h presenciales · N h de trabajo posterior»*. Cada apartado lleva un distintivo de momento y obligatoriedad, comprensible sin color.

| # | Apartado | Momento |
|:--|:--|:--|
| 01 | Objetivos de aprendizaje (observables) | — |
| 02 | Antes de venir a clase: lectura breve, contexto e historia, test diagnóstico | **Antes** (30 min) |
| 03 | Fundamentos y formulación | **Durante** |
| 04 | Experimentación interactiva: predicción antes de simular | **Durante** |
| 05 | Problemas resueltos | **Durante** |
| 06 | Programación científica: Julia, VS Code y Claude Code | **Durante** |
| 07 | Trabajo posterior: problemas, código, tests y entregable E0x | **Después** |
| 08 | Autoevaluación conceptual y numérica con retroalimentación | **Después** |
| 09 | Para profundizar: historia ampliada, Lean 4, formulaciones avanzadas | **Profundizar** |
| 10 | Referencias: bibliografía, datos y software | — |

- **Página o páginas.** Un capítulo puede repartirse en varias páginas si es necesario, pero el orden y las marcas se mantienen. Nunca habrá páginas «esqueleto».
- **Sin cupos.** No se exige el mismo número de simulaciones, figuras, hitos o demostraciones por capítulo: cada recurso justifica su utilidad.
- **Guion para el profesor.** Cada capítulo incluye un guion de sesión con los minutos de la tabla anterior. Un test comprueba que suman 240.

### Criterios de aceptación de un capítulo

1. Correspondencia con los resultados de aprendizaje y las guías.
2. Viable en 240 min.
3. Separación clara entre presencial, autónomo y ampliación.
4. Ejemplos resueltos y ejercicios propuestos.
5. Utilidad docente real de cada interactivo.
6. Código Julia probado y contrastado científicamente.
7. Tests conceptuales y numéricos con retroalimentación razonada.
8. Referencias históricas y científicas pertinentes y verificadas.
9. Contribución explícita al proyecto.
10. Coherencia editorial con el resto del libro.
11. **Microevaluación formativa integrada** (decisión del profesor,
    2026-11-28):
    - cada subsección conceptual con al menos una actividad breve (1–5 min)
      de autocomprobación, dentro de los minutos de `temario.toml`;
    - retroalimentación explicativa, intentos ilimitados y sin puntuaciones;
    - respuestas numéricas desde el JSON de Julia;
    - predecir → experimentar → interpretar en los interactivos;
    - autoevaluación de 8–10 min al final de la sesión;
    - lo comprueba `scripts/comprobar_microevaluacion.py`.
12. **Historia, ciencia e ingeniería** (decisión del profesor, 2026-11-28):
    - una o dos fichas culturales por capítulo, con fuentes verificables y
      derechos registrados, sin minutos añadidos;
    - cinco cajas: Historia de la ingeniería · La idea que cambió el
      cálculo · Ingeniería en el mundo real · ¿Sabías que…? · Cuando la
      ingeniería falla.
13. **Apoyo visual** (decisión del profesor, 2026-11-28; ADR-014):
    - **directiva de máxima densidad gráfica** (profesor, 2026-11-28):
      todas las sesiones, secciones y subsecciones, de teoría y de prácticas,
      llevan **tantas figuras y gráficos explicativos como sea posible**.
      Incluye esquemas, diagramas, gráficas de resultados, figuras de
      enunciado y de solución, e interactivos;
    - cada figura tiene una función didáctica concreta (explicar, plantear,
      comparar, verificar); no se añaden figuras decorativas;
    - figuras de ejercicios, problemas y autoevaluación propias, con
      geometría, cargas, apoyos, cotas y signos coherentes con ADR-010 y
      ADR-012;
    - política híbrida: SVG, TikZ, FigureLabs y JS + SVG según la familia;
    - fuentes editables, accesibilidad, modo claro y oscuro, y procedencia
      registrada.

---

## 3. Ejercicio vertebrador: colector cilindroparabólico inspirado en La Africana

**Ajuste de secuenciación didáctica de E00** (decisión del profesor,
2026-11-28; no cambia el alcance científico):

- **F00:** E00 es una introducción simbólica (geometría, ejes, parámetros
  y clases de dato). No se calculan propiedades de secciones ni centros de
  gravedad.
- **F01:** propiedades elásticas del material (E01), sin cambios.
- **F02:** las tareas 3 y 4 de E00 (secciones, masas, centroide frente a
  centro de masas, centro de gravedad del conjunto giratorio, e_g y peso
  propio) se resuelven junto con E02, donde el peso propio motiva el
  cálculo. Siguen identificadas como E00 (`temario.toml`, «despues» de F02).
  Incluye un interactivo en el que el alumnado cambia las masas de los
  componentes y ve desplazarse el centro de gravedad.
- **F03–F05:** usan esos resultados como datos de entrada.
- **Sin datos inventados:** mientras no haya masas, áreas ni secciones
  validadas y generadas desde Julia, se trabaja en forma simbólica y se
  declara la dependencia.

Progresión: F00 Geometría → F02 Resistencia y energía (brazo aislado) → F03 Hiperestaticidad (refuerzo) → F04 Cálculo matricial (estructura transversal completa) → F05 Elementos finitos (generalizar, discretizar, comparar, verificar). En cada capítulo, los apartados 03–07 de la plantilla se apoyan en este problema común. La especificación común (§9, punto 12) es previa a cualquier capítulo.

- **Plantilla.** Desde F00, el alumnado recibe una plantilla Quarto (`proyecto/plantilla-informe.qmd`, creada el 2026-11-28 por decisión del profesor; fuera del libro hasta que se decida su publicación) con secciones E00–E05, convenios, cuaderno de seguimiento y tabla de verificaciones, que va completando. Resultado: **un único informe técnico reproducible** (formulación, código Julia, resultados, verificaciones). No hay trabajos independientes.
- **Evaluación (guía de FIM 655002; decisión del 2026-11-28).** El bloque no tiene examen y cuenta un tercio de la nota de FIM. Las secciones E00–E05 del informe son los **medios de ejecución práctica** (16 %). Su presentación y defensa en clase, en el tramo «Verificación, interpretación y presentación del trabajo posterior» de cada sesión, son los **medios orales** (17 %). La nota mínima es 5 en cada instrumento. La ponderación interna de cada sección queda a criterio del profesor. **E00–E05 se elaboran y se defienden en grupo** (decisión del profesor del 2026-12-03, que sustituye a «E00–E04 individuales y E05 en grupo» del 2026-11-28; exposición de trabajos en grupo de la metodología oficial). Los grupos los forma el alumnado y su tamaño lo fija el profesor. En la defensa se pregunta a cada integrante para asegurar la autoría y la comprensión individuales.
- **Progresión:**
  - E00: geometría y datos;
  - E01: materiales;
  - E02: brazo aislado;
  - E03: brazo reforzado;
  - E04: costilla matricial;
  - E05: análisis paramétrico, verificación e informe.
  - Todas en grupo (decisión del 2026-12-03).
- **Cargas progresivas:** peso propio, espejos, orientación respecto a la gravedad, viento idealizado. Temperatura, torsión, pandeo y vibraciones van como profundización. Se introduce la relación entre rigidez y precisión óptica.
- **Clases de dato visibles:**
  - documentado de La Africana;
  - documentado de otras plantas;
  - medido;
  - resultado numérico;
  - geometría idealizada;
  - parámetro sintético;
  - hipótesis docente.
- **Aviso fijo:** «Secuencia de modelos docentes idealizados; no es un cálculo industrial certificado ni reproduce planos constructivos no disponibles».

---

## 4. Ciencia y código

- **Lenguajes:**
  - **Julia** es el lenguaje principal y común.
  - **MATLAB, Python y otros lenguajes:** su código (CALFEM, repositorios previos) es documentación; lo necesario se adapta a Julia *(revisión del 2026-11-28, ADR-001; sustituye a «Python para verificación» y «equivalencias MATLAB/Octave»)*.
  - **JS/TS:** solo para construir el libro.
  - **Lean 4:** profundización puntual.
- **`FIM.jl`.** Biblioteca docente incremental inspirada en CALFEM y sin cajas negras: el alumnado completa las funciones elementales, la transformación, el ensamblaje, el contorno, la resolución y los esfuerzos.
- **Referentes:**
  - CALFEM MATLAB: metodología, funciones, ejemplos graduados, manuales;
  - CALFEM Python: documentación y fuente de resultados de referencia;
  - Asap.jl: cálculo matricial en Julia;
  - Ferrite.jl: implementación del MEF;
  - Gridap.jl: formulación variacional;
  - Pluto.jl: evaluar.
- **Programación asistida con IA**, en el apartado 06 (Durante) y en el 07 (Después). Secuencia:
  1. Especificación física y matemática.
  2. Predicción.
  3. Prompt razonado.
  4. Plantilla.
  5. Implementación incremental.
  6. Tests independientes.
  7. Depuración, incluida la **detección de errores sembrados** (transformación, orden de GDL, contorno, unidades, signos).
  8. Interpretación.
  9. Registro del uso de IA.
- **Vía gratuita.** Siempre hay una vía equivalente sin IA de pago. JuliaDo y ClaudeDo se usan como formación complementaria.
- **Benchmarks B-xx desde el inicio:** muelles, barras, celosías, vigas, hiperestáticas, pórticos y colector idealizado. Para cada uno: fuente (analítica, propia, biblioteca independiente o experimental) y tolerancias |a−b| ≤ atol + rtol·|b| justificadas por la escala.
- **Ejecución.** Se mantiene `execute.enabled: false`. Las cifras del texto salen de `data/referencia/*.json`, generado y probado en Julia, mediante el shortcode `num`. El código mostrado sale de ficheros probados. Los interactivos JS se contrastan con el mismo JSON.

---

## 5. Historia, datos y narrativa visual (integradas en los capítulos)

- **Directriz editorial permanente «Historia, ciencia e ingeniería»**
  (2026-11-28):
  - el libro incorpora, dosificadas, pequeñas historias contrastadas
    (personas, construcciones, empresas, controversias, fallos y evolución
    de los métodos de cálculo);
  - formato: cinco cajas culturales con `::: fuentes` obligatorio y
    `::: reflexion` opcional;
  - primer caso: Hooke en F01;
  - después: Castigliano, Clapeyron, Maxwell, Betti, Mohr, métodos
    matriciales, MEF e industria termosolar.
- **Historia.** Va en «Antes de clase» y en «Para profundizar». Algunos conceptos se introducen desde su problema original: el voladizo de Galileo (F02), la reciprocidad de Maxwell (F03), Turner–Clough–Martin–Topp (F04). Una cronología breve del MEF y de la tecnología termosolar (EuroTrough, SENERtrough, La Africana) acompaña a F00 y F05. Todo con fuente primaria o abierta verificada.
- **Datos abiertos con ficha** (unidades, procedencia, licencia, clase):
  - Sener;
  - SolarPACES;
  - PSA;
  - Nevada Solar One: Egerer et al., *Scientific Data* 11, 98 (2024), DOI 10.1038/s41597-023-02896-4 (verificado en la Fase 0; datos en OEDI, DOI 10.25984/2001061, CC BY 4.0). Es otra planta y otro colector: sirve para contrastar órdenes de magnitud, no para dimensionar La Africana;
  - ensayos de materiales.
- **Narrativa visual** inspirada en el periodismo de datos de EL PAÍS: gráficos anotados, vistas coordinadas, escenarios. La tecnología debe **ahorrar tiempo docente o mejorar la comprensión**; el alumnado no aprende D3, Svelte, Lean ni MapLibre.

| Tecnología | Uso |
|:--|:--|
| Quarto | Entorno único de aprendizaje |
| OJS, Observable Plot, D3, SVG | Conceptos complejos durante la explicación |
| Svelte + TS + Vite (en `interactive/`) | Solo para interactivos de mayor complejidad (ensamblaje, editor de la costilla), si P02 lo justifica |
| MapLibre | Mapa de contexto en F00, si aporta |
| SVG propio | Base técnica: esquemas mecánicos, figuras de ejercicios y diagramas de esfuerzos (ADR-014) |
| TikZ | Diagramas matemáticos y tipográficamente densos; se versionan el `.tex` y el SVG generado (ADR-014) |
| FigureLabs | Ilustraciones conceptuales, históricas e industriales y portada, con revisión técnica y licencia verificada; nunca figuras con cotas o signos (ADR-014) |
| Reveal.js y Typst | Diapositivas de clase y cuadernos imprimibles (más adelante) |

- **Vista sin JS.** Toda página tiene una vista útil sin JS. Teclado, foco, contraste AA y movimiento reducido son obligatorios.
- **Identidad editorial propia**, con tokens claro y oscuro.

### Prototipos (Fase 2; ramas o worktrees)

| | Objetivo | Capítulo |
|:--|:--|:--|
| P01 | Tensor y Mohr 3D (OJS + D3) contrastado con Julia | F01 |
| P02 | Ensamblaje matricial (Svelte + D3) contrastado con un **núcleo Julia mínimo** en ≥3 benchmarks | F04 |
| P03 | Geometría paramétrica del colector, idéntica a E00 | F00 |
| P04 | Del campo solar a la discretización (Closeread frente a implementación propia) | F00/F05 |
| P05 | Mapa de contexto de la planta (MapLibre; teselas, atribución y términos verificados) | F00 |
| P06 | Misma figura (roseta de E01) en SVG, TikZ y FigureLabs para fijar la política gráfica (ADR-014) | Transversal |

- **Criterios de cada prototipo:**
  - utilidad docente (comprender una ecuación, descubrir relaciones, intuición física, detectar errores, uso real en clase);
  - corrección científica (tolerancias abs+rel);
  - accesibilidad;
  - rendimiento (≤150 kB gz es un objetivo, no un límite);
  - mantenimiento (versiones fijadas, build reproducible).

---

## 6. Reutilización, licencias y gobernanza

- **Reutilización.** Se copia y adapta la infraestructura de resistencia y resonancia, con sus tests y registro de procedencia (repositorio, commit, archivo, licencia, cambios):
  - motor de ejercicios con tolerancias;
  - `pregunta`, `num`, `codigo`;
  - `bloques.lua`;
  - referencia JSON desde Julia;
  - `tensiones.js` y `Tensiones.jl`;
  - modo clase;
  - `no_publicar.py`;
  - navegación desde temario con duraciones;
  - SCSS;
  - plantilla de unidad de resonancia.
  - Todo ello en una extensión local `_extensions/fim`.
  - Nada de esto se hace antes de la Fase 1. No se modifican los repositorios de origen.
- **Licencias.** MIT para el código y CC BY-SA 4.0 para el contenido original, **confirmadas el 2026-11-28** (`LICENSE`, `LICENSE-CONTENIDO`, `CITATION.cff`). Los terceros conservan su licencia. Código, texto, figuras y datos se revisan por separado.
- **Gobernanza:**
  - `AGENTS.md` canónico; `CLAUDE.md` = `@AGENTS.md` + lo específico de Claude Code;
  - ADR;
  - identificadores permanentes (F, E, P, B);
  - estados de validación: borrador IA → científica → computacional → tecnológica → **docente (profesor)**.
- **Privacidad:**
  - `privado/`: protegido en Git, en el render y con una comprobación post-render.
  - `planificacion/`: no se publica en Pages, pero es visible en GitHub, así que no contiene material de terceros.

## 7. Arquitectura del repositorio (objetivo)

```text
fim/
├── AGENTS.md · CLAUDE.md · _quarto.yml · temario.toml → _navegacion.yml
├── _extensions/fim/            # Lua, shortcodes, SCSS
├── index.qmd · chapters/f00…f05/   # plantilla de 10 apartados
├── proyecto/plantilla-informe.qmd  # informe E00–E05 del alumnado
├── ejercicios/ (preguntas.yml)  · practicas/ (labs Julia: plantilla + tests)
├── assets/{css,js,figures}/    · interactive/ (Svelte, solo si P02 lo justifica)
├── code/julia/FIM.jl/ · code/julia/referencia/ → data/referencia/*.json
├── data/ (con ficha) · references/   # sin code/python ni code/matlab (ADR-001, 2026-11-28)
├── planificacion/ (no publicada) · privado/ (no versionada)
└── scripts/ · tests/infra/ · tests/ciencia/
```

## 8. Prioridades (cada fase requiere autorización expresa)

| | Resultado |
|:--|:--|
| **P0 · Fase 0** | Plan Maestro, contexto curricular, gobernanza |
| P1 · Fase 1 | Infraestructura Quarto reutilizada y plantilla de capítulo |
| P2 · Fase 2 | Prototipos P01–P05 con núcleo Julia mínimo |
| P3 · Fase 3 | `FIM.jl` (núcleo matricial) |
| P4 | Capítulos. Orden de **desarrollo**: especificación común del colector (ya en la Fase 0) → F04 → F03 → F02 → F01 → F05 → F00. Orden de **aprendizaje**: F00 → F05 |
| P5 | Proyecto y plantilla de informe integrados |
| P6 | Ampliaciones; publicación con permiso (`ENABLE_PAGES`) |

**Excepción documentada al orden de desarrollo** (decisión del profesor,
2026-11-28). El **itinerario docente no cambia**: F00 → F05. Sí cambia el
**orden de implementación técnica**, que se organiza por oleadas:

| Oleada | Contenido | Condición de paso |
|:--|:--|:--|
| 1 | Núcleo mínimo de `FIM.jl` (Fase 3 adelantada parcialmente) + F01 (capítulo de referencia) + F00, en tres líneas paralelas | Puerta de calidad: API estable, benchmarks declarados en verde y F01 aceptado como referencia |
| 2 | F04, sobre `FIM.jl` | Revisión docente de F04 |
| 3 | F02 y F03, con el formato probado en F01 | Revisión docente |
| 4 | F05 (proyecto integrador) | Revisión docente |

- **Motivos:**
  - el desarrollo depende sobre todo del núcleo Julia, de los datos de
    referencia (ADR-002) y de la revisión docente, no de la velocidad de
    escritura;
  - un capítulo de referencia evita rehacer los demás.
- **Las Fases 2 y 3 no desaparecen:**
  - los prototipos P01–P05 se integran en sus capítulos cuando se
    necesitan y tras verificarse (P01 en F01, P02 en F04);
  - la Fase 3 se adelanta solo con el núcleo mínimo (ADR-009), que se
    amplía de forma incremental.
- **Trazabilidad:** el orden anterior (F04 → F03 → F02 → F01 → F05 → F00)
  queda en la fila P4. La coordinación de la oleada 1 está en
  [oleada-1.md](oleada-1.md). La de la oleada 2 (F04, F03 y F02 en paralelo; F05 en preparación; aprobada el 2026-11-28), en [oleada-2.md](oleada-2.md).

---

## 9. Fase 0 documental (lo único que se ejecuta al aprobar)

La investigación web (CALFEM, fuentes históricas y de datos) puede delegarse en subagentes de solo lectura. La integración y la redacción las hago yo.

1. `planificacion/plan-maestro.md`: esta v3.
2. `planificacion/correspondencia-curricular.md`: matriz 280002/280003/101251/655013 ↔ previos ↔ F00–F05 ↔ resultados de aprendizaje, con la carga oficial de FIM. Se hace a partir de `privado/`, resumida sin citas extensas. **Si faltan guías (incluida la de FIM), queda marcado como pendiente y te aviso.**
3. `planificacion/adr/`: 001 Julia · 002 JSON de referencia con `execute` desactivado · 003 Svelte condicionado · 004 MapLibre y teselas · 005 Closeread · 006 extensión local · 007 clases de dato · 008 `AGENTS.md`/`CLAUDE.md` · 009 núcleo Julia mínimo.
4. `planificacion/inventario-reutilizacion.md`: resistencia, resonancia, JuliaDo, ClaudeDo, LeanLab. Para cada componente: commit, archivo, licencia y acción (copiar, adaptar o desde cero). Solo lectura.
5. `planificacion/estudio-calfem-y-referencias.md`: CALFEM MATLAB y Python, Asap.jl, Ferrite.jl, Gridap.jl y Pluto.jl, con el mapeo de nombres hacia `FIM.jl`.
6. `planificacion/benchmarks.md`: catálogo B-xx.
7. `planificacion/fuentes-historia-datos.md`: hitos y conjuntos de datos con URL y estado (verificado o pendiente). Nada sin verificar se presenta como hecho.
8. `planificacion/procedencia.md`: plantilla de registro y estados de validación.
9. `AGENTS.md` canónico, que absorbe y actualiza las reglas de `CLAUDE.md`: Julia, sesión como unidad, plantilla de capítulo, criterios de aceptación, proyecto, tecnologías al servicio de la docencia, bloque estructural (hoy Bloque III), 655013, `privado/`. `CLAUDE.md` queda reducido a `@AGENTS.md` + lo específico de Claude Code.
10. **Identidad:**
    - `_quarto.yml`: título, subtítulo, «FIM · Bloque III» (inicialmente «Bloque II»; renombrado el 2026-11-28 según la guía 655002).
    - `index.qmd`: Bloque III, destino 655013, tabla F00–F05 con pregunta, horas presenciales y autónomas, entregable; proyecto visible desde la portada, en texto, sin imágenes de terceros.
    - `README.md`.
    - Denominación final (2026-11-28): «Bloque III · Fundamentos de Ingeniería Estructural», como en la guía oficial; Bloque I = Termodinámica y Fluidos, Bloque II = Máquinas.
11. **Protección** de `privado/` y `planificacion/`: exclusión en `project.render`, comprobación en `scripts/check_site.py` y su test. Es el único cambio de código, y es de infraestructura.
12. `planificacion/especificacion-colector.md`: especificación común del colector docente, documental y sin código:
    - geometría paramétrica (parábola, apertura, focal, módulos);
    - ejes globales y locales;
    - unidades SI y convenios de signos;
    - materiales y secciones;
    - tipologías (brazo, tirante, costilla, celosía o pórtico);
    - hipótesis;
    - apoyos y cargas (peso propio, espejos, orientación, viento idealizado);
    - modelos E00–E05 y qué datos y funciones hereda cada uno.
    - Cada valor lleva su clase de dato. Lo no documentado de La Africana se declara como hipótesis docente.
13. `planificacion/lean-formalizaciones.md`: catálogo breve de formalizaciones posibles (Lean 4 + Mathlib), con capítulo asociado, enunciado informal, dificultad estimada y relación con LeanLab. Sin implementar.

No se añaden LICENSE, dependencias, capítulos, prototipos, código científico ni la plantilla del alumnado. No se hace commit, push ni Pages.

## Verificación de la Fase 0

- Denominación del bloque coherente en todo el repositorio: «Bloque III · Fundamentos de Ingeniería Estructural» (guía 655002).
- `python3 -m unittest discover -s tests -v`, después `quarto render` y después `python3 scripts/check_site.py`: todo en verde. El test nuevo falla con un fichero señuelo temporal en `privado/` o en `planificacion/`.
- Revisión de `index.qmd` en el navegador a 375 px y escritorio: teclado, foco y consola sin errores.
- `CLAUDE.md` importa `@AGENTS.md` sin duplicar reglas.
- Sumas: 240 por sesión, 1200 en total y 30 h autónomas (revisado el 2026-11-28; antes ≈ 21,6 h).
- Las referencias de historia y datos tienen su estado y URL.
- Presentación de `git diff` para tu revisión, sin commit.
- **Informe final:** documentos generados, comprobaciones realizadas, `git diff`, cuestiones pendientes y propuesta concreta de la Fase 1.

## Única cuestión pendiente

Carga no presencial del bloque estructural (Bloque III). La guía de FIM (655002) solo da la carga de la asignatura completa; ver [correspondencia curricular](correspondencia-curricular.md), decisión 6.
