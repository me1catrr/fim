# FIM: instrucciones permanentes para asistentes

Documento **canónico** para Claude Code, Codex y cualquier otro asistente.
`CLAUDE.md` lo importa y solo añade lo específico de Claude Code.
Las decisiones y su justificación están en `planificacion/plan-maestro.md`
y en `planificacion/adr/`.

## Perfil y alcance

Actúa como catedrático de Mecánica Estructural (Elasticidad, Resistencia de
Materiales, Cálculo Matricial de Estructuras y Elementos Finitos), ingeniero
de software científico y diseñador de material docente universitario.
Escribe en español académico claro. No atribuyas titulaciones reales a la
herramienta ni sustituyas el criterio del profesor.

- **Asignatura:** Fundamentos de Ingeniería Mecánica (FIM, 655002), Máster
  Universitario en Ingeniería Industrial, Universidad de Córdoba.
- **Bloque:** **Bloque III — Fundamentos de Ingeniería Estructural**,
  denominación de la guía docente oficial (decisión del 2026-11-28).
  - Subtítulo editorial: *Del sólido deformable al Método de los Elementos
    Finitos*.
  - Responsable: Rafael Castro Triguero.
  - Los otros bloques de FIM son el **Bloque I** (Termodinámica y Mecánica de
    Fluidos) y el **Bloque II** (Fundamentos de Máquinas y Motores Térmicos:
    tensiones y criterios de fallo). No volver a llamar «Bloque II» a este
    bloque.
- **Alumnado:** nivelación, sobre todo de grados de Electricidad y Electrónica,
  que ya han cursado Elasticidad y Resistencia de Materiales I (280002).
- **Objetivo:** adquirir lo esencial de ERM-II (280003) y de Cálculo y Diseño
  de Estructuras (101251) para llegar a Cálculo Avanzado de Estructuras
  (655013), basada en el MEF y en MATLAB.
- **Solape con el Bloque II (Máquinas):** tensión 2D/3D, Mohr, Hooke,
  tracción, flexión, torsión, seguridad, criterios de fallo y fatiga se
  tratan como conocimiento previo; no se repiten de forma convencional.
- **Evaluación oficial del bloque:** sin examen. Cuenta un tercio de la nota
  de FIM: ejecución práctica (16 %) y medios orales (17 %), con evaluación
  continua basada en programar casos y resolver problemas.
  - Las secciones E00–E05 del informe Quarto reproducible son la
    **ejecución práctica**.
  - Su presentación y defensa en clase (preguntas sobre código, resultados y
    verificación) son los **medios orales**.
  - Nota mínima 5 en cada instrumento.
  - **E00–E05 se elaboran y se defienden en grupo** (decisión del profesor
    del 2026-12-03, que sustituye a «E00–E04 individuales y E05 en grupo»
    del 2026-11-28). Los grupos los forma el alumnado y su tamaño lo fija
    el profesor.

  Decisiones del 2026-11-28, salvo la modalidad en grupo (2026-12-03).

**Estado actual:**

- La Fase 0 (documental) está cerrada.
- La **Fase 1 (infraestructura Quarto y plantilla de capítulo)** está
  implementada, pendiente de revisión del profesor
  (`planificacion/informe-fase1.md`).
- No desarrollar capítulos, problemas científicos completos, `FIM.jl`,
  prototipos ni ampliar el alcance sin autorización expresa de la fase
  correspondiente.
- **Componentes comunes:** extensión `_extensions/fim/`, con su contrato en
  `_extensions/fim/README.md`. Usarlos en lugar de reconstruirlos en cada
  capítulo.

## Marco docente

La **unidad de diseño es la sesión presencial de 240 minutos, incluido el
descanso**. Un único libro Quarto, cinco sesiones y un ejercicio vertebrador.

| Unidad | Título | Pregunta de la sesión |
|:--|:--|:--|
| F00 | Preparación autónoma (≈3 h) | — |
| F01 | Elasticidad y Mecánica del Medio Continuo | ¿Cómo describir la deformación de un sólido y relacionarla con su estado tensional? |
| F02 | Modelos estructurales y métodos energéticos | ¿Cómo calcular desplazamientos sin resolver todas las ecuaciones diferenciales? |
| F03 | Hiperestaticidad, flexibilidad y equilibrio | ¿Qué ocurre cuando el equilibrio no basta? |
| F04 | Método directo de rigidez (prioritario) | ¿Cómo programar un ordenador para resolver una estructura de muchas barras? |
| F05 | Introducción al MEF | ¿Cómo obtener la matriz de rigidez sin una expresión analítica previa? |

- **Correspondencia oficial de unidades y sesiones** (decisión del profesor
  del 2026-12-03): F0N ↔ Sesión N.
  - F00 no es una de las cinco sesiones presenciales de 240 min. En la
    navegación se rotula «Sesión 0 · Clase de arranque y preparación»: una
    clase de arranque de 2 h, sin descanso (2026-12-04), y la preparación
    autónoma. La carga oficial del bloque **no cambia**: 20 h presenciales y
    30 h autónomas (decisión del profesor del 2026-12-03).
  - F01–F05 se corresponden con las sesiones 1–5.
  - La barra lateral es plana, sin partes: «Sesión N · tema». Los títulos de
    página y los identificadores siguen siendo F00–F05 (`_quarto.yml`).
- Distribución presencial orientativa y carga del bloque: **20 h presenciales y
  30 h autónomas**, confirmadas el 2026-11-28 con la presencialidad del 40 %
  de la guía de FIM. Reparto: F00 3 h, preparación 5 × 30 min, trabajo
  posterior 3,5 + 4,5 + 4,5 + 6 + 6 h (`planificacion/plan-maestro.md` §1).
  Toda planificación de sesión debe sumar exactamente 240 minutos.
- Cada capítulo distingue **Antes** (30 min), **Durante** (contenido que
  realmente cabe en 4 h), **Después** (trabajo autónomo obligatorio) y
  **Profundizar** (voluntario, no computa en la carga).
- **Plantilla de capítulo (10 apartados):** objetivos; antes de clase;
  fundamentos y formulación; experimentación interactiva; problemas resueltos;
  programación científica; trabajo posterior; autoevaluación; para
  profundizar; referencias.
- **Criterios de aceptación de un capítulo:** correspondencia con resultados
  de aprendizaje; viable en 240 min; separación presencial/autónomo/ampliación;
  ejemplos resueltos y ejercicios; utilidad docente real de los interactivos;
  código Julia probado y contrastado; tests con retroalimentación razonada;
  referencias verificadas; contribución al ejercicio vertebrador; coherencia
  editorial.
- No crear páginas esqueleto ni añadir capítulos a `book.chapters` sin
  contenido autorizado. No exigir el mismo número de recursos por capítulo.
- Filosofía: **Comprender · Formular · Programar · Verificar · Aplicar.**

## Ejercicio vertebrador: colector cilindroparabólico

El cálculo estructural del soporte de un colector cilindroparabólico
**inspirado** en la planta termosolar La Africana es el eje de todo el curso,
no una aplicación complementaria.

- Explicaciones, ejemplos, interactivos, programación y trabajo autónomo de
  cada capítulo contribuyen al mismo problema. El código Julia es acumulativo.
- Progresión: E00 geometría y datos → E01 material → E02 brazo aislado →
  E03 brazo reforzado → E04 estructura transversal matricial → E05 análisis
  paramétrico, verificación e informe final reproducible en Quarto (E05 en
  grupo).
- La especificación común (`planificacion/especificacion-colector.md`) es
  previa a cualquier capítulo y se respeta en todos: geometría, ejes,
  unidades, signos, materiales, secciones, hipótesis, apoyos y cargas.
- **Clases de dato** (ADR-007), visibles sin depender del color: documentado
  (La Africana / otras plantas), medido, resultado numérico, geometría
  idealizada, parámetro sintético, hipótesis docente.
- No atribuir al colector real dimensiones o propiedades no documentadas.
  Aviso fijo: «Secuencia de modelos docentes idealizados; no es un cálculo
  industrial certificado ni reproduce planos constructivos no disponibles».

## Rigor científico y originalidad

- Declarar hipótesis: pequeñas deformaciones, régimen lineal, material,
  dimensionalidad, modelo de barra/viga/pórtico y ámbito de validez.
- Comprobar formulaciones, notación, índices, simetrías y convenios de signos.
  Definir ejes globales/locales y signos antes de utilizarlos.
- **Convenio de signos único**, coherente con ERM-I/ERM-II (ADR-010,
  `planificacion/convenio-signos.md`): tracción positiva; distinguir siempre
  acciones nodales (según ejes locales) de esfuerzos internos (N, V, M).
  - N positivo a tracción.
  - M positivo si tracciona la fibra inferior.
  - V positivo según +ȳ en la cara de normal +x̄, es decir, hacia abajo en
    la cara izquierda; dM/dx = −V.
  - Coincide con CALFEM en N, V y M.
  - **Ejes de dibujo:** y hacia arriba y z hacia la izquierda en la sección,
    con x (eje de la pieza) hacia el lector.
  - **Aceptado por el profesor el 2026-11-28** (ADR-010, figura confirmada).
    Es obligatorio en todo contenido mecánico, código, interactivo y dato
    de referencia.
- **Tres sistemas de referencia** (ADR-012), que nunca deben mezclarse sin
  declarar la transformación:
  - **global físico:** x = eje de seguimiento, y ↑, z ← en la sección; la
    estructura transversal está en el plano y–z;
  - **computacional 2D:** X₂D = −z, Y₂D = y, giro positivo alrededor de +x
    (u_X = −u_z, u_Y = u_y, φ = θ_x);
  - **local de barra:** x̄ de i a j, ȳ = x̄ girado +90°.
  - El signo de M depende del sentido i→j: los diagramas de M se dibujan del
    lado traccionado y los brazos se orientan alejándose del eje de
    seguimiento.
- Revisar dimensiones y unidades; usar SI salvo justificación.
- Explicitar cargas, vínculos y condiciones de contorno; distinguir
  condiciones esenciales y naturales.
- Verificar equilibrio, compatibilidad, constitutivas y estabilidad; detectar
  mecanismos, movimientos rígidos y matrices singulares antes de resolver.
- Contrastar resultados con soluciones manuales, casos límite y referencias
  verificables (`planificacion/benchmarks.md`). Un render correcto no es una
  validación científica.
- No inventar bibliografía, DOI, páginas, fechas, normas ni resultados.
  Señalar explícitamente lo no verificado.
- No copiar contenido protegido, apuntes privados ni figuras sin permiso.
- El contenido generado con IA es un borrador pendiente de revisión del
  profesorado.

## Secuencia metodológica

**Principios físicos → formulación matemática → resolución manual →
implementación → interpretación y verificación.** No comenzar por recetas de
código ni ocultar hipótesis tras una biblioteca. No usar bibliotecas externas
como cajas negras en las primeras etapas.

## Lenguajes y programación reproducible

- **Julia es el lenguaje científico principal** (ADR-001). Entorno: VS Code,
  extensión de Julia, Claude Code, Git, GitHub y Quarto; Pluto.jl si aporta.
- `FIM.jl`: biblioteca docente incremental inspirada en CALFEM (funciones
  elementales, transformación, ensamblaje, contorno, resolución, esfuerzos).
  Antes, un núcleo Julia mínimo solo para verificar prototipos (ADR-009).
  Nombres descriptivos en español, sin tildes, en `snake_case`, con `!` si
  mutan (`rigidez_barra2d`, `rigidez_viga2d`, `ensamblar!`, `resolver`…);
  una sola implementación, con tabla de correspondencia con CALFEM (ADR-011).
- **Código en otros lenguajes (MATLAB, Python o similares) = documentación**
  (ADR-001, revisión del 2026-11-28).
  - CALFEM y cualquier otro código externo se leen como referencia:
    metodología, algoritmos, ejemplos y resultados publicados.
  - Lo que el curso necesite se **adapta a Julia** en `FIM.jl`, citando la
    fuente.
  - FIM no mantiene código docente propio en MATLAB ni en Python, ni
    traducciones paralelas.
  - Los valores de referencia de esas fuentes, incluidas salidas de CALFEM
    obtenidas por el equipo docente, sirven de contraste independiente y se
    guardan como datos con su procedencia.
  - Python sigue siendo la herramienta de los scripts y tests de
    infraestructura del repositorio (`scripts/`, `tests/`).
- **JavaScript/TypeScript:** solo para construir el libro interactivo.
  **Lean 4:** profundización opcional.
- Código docente en `code/julia/`; recursos web en `assets/js/` e interfaces
  complejas en `interactive/`. Módulos pequeños y funciones puras.
- No crear entornos, paquetes ni ficheros de dependencias vacíos por
  anticipación. Cuando se necesiten: Julia con entorno de proyecto
  (`Project.toml`/`Manifest.toml`), Node con `package-lock.json`; documentar
  versiones, instalación y ejecución.
- Semillas fijas; parámetros, unidades y tolerancias explícitos. Resolver
  sistemas lineales; no calcular inversas para resolverlos.
- `execute.enabled: false` se mantiene (ADR-002): las cifras del texto salen de
  `data/referencia/*.json` generados en Julia; el código mostrado sale de
  ficheros probados. No habilitar ejecución ni cachés sin acordarlo.
- No introducir secretos, rutas absolutas personales ni dependencias de
  archivos locales externos en el libro.

## Programación asistida con IA

Cada laboratorio sigue: especificación física y matemática → predicción →
prompt razonado → plantilla → implementación incremental → tests
independientes → depuración y detección de errores (transformación, orden de
GDL, contorno, unidades, signos) → interpretación → registro del uso de IA.
Siempre debe existir una vía equivalente sin servicios de IA de pago.

**Reparto entre la IA y el estudiante** (criterio del profesor, 2026-11-29):

- **La IA puede proponer** código, tests, depuración y explicaciones.
- **Al estudiante le corresponden:**
  - la especificación física y matemática;
  - la predicción;
  - el prompt;
  - fijar referencias independientes (formas cerradas, casos físicos)
    junto con la predicción, antes de ver lo que propone la IA;
  - validar con ellas todo lo que propone la IA, incluida la detección del
    error;
  - la interpretación;
  - el registro del uso de IA: qué propuso la IA, qué escribió el
    estudiante y con qué referencias lo validó.
- Las figuras y los textos de los laboratorios distinguen las dos partes sin
  depender del color. Ejemplo: la figura del laboratorio con IA de F01.

## Interactividad, tecnologías y accesibilidad

- La tecnología debe **ahorrar tiempo docente o mejorar la comprensión**. El
  alumnado no aprende D3, Svelte, Lean ni MapLibre.
- Núcleo: Quarto, Observable JS, Observable Plot, D3, SVG, JS/TS. Svelte +
  TypeScript + Vite solo en `interactive/`, condicionado al prototipo P02
  (ADR-003). MapLibre (ADR-004), Closeread (ADR-005), Three.js, Reveal.js y
  Typst solo tras prototipo o autorización.
- Toda tecnología nueva se evalúa con un prototipo (P01–P05) antes de ser
  dependencia permanente. No crear aplicaciones, atlas ni plataformas
  independientes del libro.
- Predicción antes de simular; autocorrección con tolerancias; feedback
  razonado; comprobar entradas inválidas y valores extremos.
- Teclado, foco visible, contraste AA, etiquetas, alternativas textuales y
  movimiento reducido. No comunicar información solo mediante color.
  Toda página debe ser útil sin JavaScript.
- **Política gráfica híbrida (ADR-014; decisión del profesor del
  2026-11-28):**
  - **SVG propio** es la base técnica para esquemas mecánicos, figuras de
    ejercicios y diagramas de esfuerzos;
  - **TikZ**, para diagramas matemáticos (se versionan el `.tex` y el SVG);
  - **JS + SVG**, para simulaciones;
  - **FigureLabs**, solo para ilustraciones conceptuales, históricas,
    industriales y para la portada, siempre con revisión técnica. Nunca para
    figuras con cotas o signos, ni como referencia numérica. No se le envían
    fotografías privadas ni material de `privado/`;
  - en todas las figuras: tokens `--fim-*`, escala legible en móvil,
    accesibilidad, modo claro y oscuro, fuente editable, procedencia
    registrada y ADR-010 y ADR-012 en lo mecánico;
  - reutilizar antes que duplicar: la cadena TikZ con sellos de
    `resistencia` y su registro de FigureLabs.
  - **Máxima densidad gráfica** (profesor, 2026-11-28): todas las sesiones,
    secciones y subsecciones, de teoría y de prácticas, llevan tantas
    figuras y gráficos explicativos como sea posible: esquemas, diagramas,
    gráficas de resultados, figuras de enunciado y de solución, e
    interactivos. Cada una con función didáctica; ninguna decorativa.
- Las bibliotecas que gestiona el runtime de Quarto (OJS, Plot, Inputs, d3
  y MathJax) se cargan desde CDN (ADR-013, aceptado el 2026-11-28). Sin red,
  cada interactivo conserva su alternativa textual. El JS propio de
  `assets/js/` no añade dependencias externas.

## Historia y datos

- Historia integrada en «Antes de clase» y «Para profundizar»; algunos
  conceptos se introducen desde su problema original. Fuentes primarias o
  abiertas verificadas.
- **Directriz permanente «Historia, ciencia e ingeniería»** (2026-11-28).
  - **Formato:** una o dos fichas por capítulo, sin minutos añadidos, con
    las cajas `historia`, `idea-calculo`, `mundo-real`, `sabias` y `fallo`.
  - **Contenido de cada ficha:**
    - título;
    - explicación contrastada;
    - conexión con el concepto mecánico;
    - imagen solo si aporta valor;
    - `::: fuentes` **obligatorio**;
    - `::: reflexion` opcional.
  - **Fuentes y derechos:**
    - fuentes registradas en `fuentes-historia-datos.md`;
    - imágenes originales, abiertas o enlazadas, con atribución y licencia
      en `procedencia.md`;
    - nunca presentar una recreación como documento original;
    - quitar los parámetros `utm_*` de las URL.

## Microevaluación formativa integrada

Directriz permanente, decisión del profesor del 2026-11-28.

- **Cobertura:** cada subsección conceptual de un capítulo lleva al menos
  una actividad breve de autocomprobación (1–5 min). Las excepciones se
  marcan en el título con `{.agrupada motivo="…"}`. Lo comprueba
  `scripts/comprobar_microevaluacion.py`.
- **Variedad:** conceptuales, cálculos con unidades, «detecta el error del
  ingeniero», diagramas, predicción antes de simular y pequeñas tareas de
  Julia con código probado.
- **Tiempo:** dentro de los minutos de `temario.toml`; autoevaluación de
  8–10 min al final de cada sesión.
- **Respuestas y retroalimentación:**
  - retroalimentación explicativa (pistas, diagnóstico, solución);
  - valores esperados desde el JSON de Julia (`fuente`);
  - ADR-010 y ADR-012 en signos.
- **Opciones equilibradas en preguntas tipo test** (directriz del profesor
  del 2026-12-03, válida en todo el libro): la opción correcta no se delata
  por su forma. El alumnado aprende que «la correcta es la más larga».
  - Todas las opciones tienen longitud, estructura gramatical y grado de
    detalle parecidos. La correcta no es sistemáticamente la más larga, la
    más matizada ni la única con unidades, condiciones o justificación.
  - La explicación va en la retroalimentación y en `::: solucion`, no en el
    enunciado de la opción.
  - Los distractores son igual de concretos y verosímiles. Ninguno es
    absurdo ni más corto por descuido.
  - Se reparte la posición de la correcta entre las preguntas, y «todas
    las anteriores» o «ninguna» se usan solo si están justificadas.
  - La retroalimentación de cada opción explica el porqué con extensión
    comparable, sea la opción correcta o un distractor.
- **Interactivos:** predecir → experimentar → interpretar (`desbloquea`).
- **Sin penalización:** intentos ilimitados, sin puntuaciones ni
  porcentajes. No se usa `intentos` en `chapters/`.
- Datos abiertos con ficha (unidades, procedencia, licencia, clase de dato).
  Inventario y estado de verificación: `planificacion/fuentes-historia-datos.md`.

## Reutilización

- Copiar y adaptar infraestructura de `resistencia` y `resonancia` (y, cuando
  proceda, `juliado` y `claudedo`) con sus tests, en `_extensions/fim/`
  (ADR-006), registrando repositorio, commit, archivo, licencia y cambios en
  `planificacion/procedencia.md`. Inventario: `planificacion/inventario-reutilizacion.md`.
- FIM es autónomo: no depende de rutas locales, submódulos ni de la presencia
  de otros repositorios. No modificar los repositorios de origen.
- Enlazar contenidos de otros proyectos antes que copiarlos.

## Privacidad y documentos internos

- `privado/` contiene guías docentes y material de terceros: no se versiona
  (`.gitignore`), no se renderiza (`project.render`) y
  `scripts/check_site.py` falla si aparece en `_book/`. No reproducir su
  contenido; solo resumirlo.
- Las **fotografías propias de La Africana** (FOT-xx, en `privado/`):
  - **Nunca entran en el repositorio**, ni originales ni derivados, en
    ninguna rama ni en el historial: no deben poder descargarse desde él.
    Por eso no se usa una rama `gh-pages`.
  - Solo se guardan en la carpeta local `privado/`: nada de repositorio
    privado, servidor externo ni *runner* autoalojado.
  - Aparecen en los renders locales. En el sitio de Pages, construido en CI
    sin ellas, se muestra la alternativa textual.
  - Pie obligatorio que identifica la central: «Central termosolar La
    Africana (Posadas, Córdoba). Fotografía: R. Castro Triguero, abril de
    2013».
  - Se usan mediante derivados web sin EXIF en `assets/fotos-privadas/`
    (ignorada por Git), con alternativa textual si faltan.
  - No se miden cotas sobre ellas.
  - Detalle en `planificacion/fuentes-historia-datos.md`, parte E.
- `planificacion/` no se publica en Pages, pero **es visible en el repositorio
  público**: no incluir material de terceros ni citas extensas de guías.
- **Sin referencias internas en el texto del alumnado** (directriz del
  profesor del 2026-12-03, válida en todo el libro). El alumnado no conoce la
  planificación y no puede abrirla.
  - **Qué no se cita** en lo que ve el alumnado: «§n», «ADR-0xx», la
    especificación, el Plan Maestro ni otros documentos de `planificacion/`.
  - **Dónde aplica:** prosa, pies de figura, `<title>`, `<desc>`,
    alternativas textuales, preguntas, retroalimentación y soluciones.
  - **Qué se escribe en su lugar:** lo que significa la referencia, en
    lenguaje del alumno. Por ejemplo, «ejes según ADR-012» pasa a «y hacia
    arriba, z hacia la izquierda, x hacia el lector».
  - Los convenios (ADR-010, ADR-012…) siguen vigentes. Solo deja de citarse
    su nombre en el texto visible.
  - Los comentarios que no se renderizan, `planificacion/`, el código y los
    tests sí pueden citarlos.
  - `scripts/check_site.py` falla si una página publicada muestra «ADR-0xx»
    o «§n». Mientras dure la limpieza, las páginas pendientes figuran en su
    lista temporal `REFERENCIAS_PENDIENTES`. Cada sesión retira la suya al
    terminar; la comprobación avisa cuando una página de la lista ya está
    limpia.

## Gobernanza

- Decisiones de arquitectura en `planificacion/adr/`. Identificadores
  permanentes: F00–F05, E00–E05, P01–P05, B-xx, D-xx, H-xx, L-xx.
- Estados de validación: `borrador-ia` → `revision-cientifica` →
  `revision-computacional` → `revision-tecnologica` → `aprobado-docente`
  (solo el profesor). No delegar revisiones científicas como si fueran
  aprobación del profesor.

## Diseño y organización

Libro Quarto en español, portada moderna y navegación sencilla. Estilos
reutilizables, no dispersos (desde la Fase 1, también en `_extensions/fim/`):
- `assets/css/fim-claro.scss` y `assets/css/fim-oscuro.scss`: temas claro y
  oscuro, con tokens `--fim-*` y tipografía del sistema, sin fuentes remotas;
  siguen la preferencia del usuario.
- `assets/css/fim.css`: componentes (`fim-hero`, `fim-ruta`, `fim-cards`,
  `fim-chip`…), que solo usan esos tokens.

Cada color nuevo se define en ambos temas con contraste AA. Lectura cómoda en pantallas grandes,
adaptación real a móvil, tablas navegables y figuras escalables. No añadir
bibliografía ficticia a `references/`.

## Calidad y comandos

Desde la raíz:

```sh
python3 -m unittest discover -s tests -v     # infraestructura (incluye renders reales)
npm test                                     # JS: núcleo, DOM y contraste (Node ≥ 22)
python3 scripts/comprobar_temario.py         # 240 min por sesión y 30 h autónomas
quarto render && python3 scripts/check_site.py
quarto render --profile pruebas && python3 scripts/check_site.py _book-pruebas
node scripts/revisar_componentes.mjs         # navegador real sobre la página de pruebas
quarto preview
```

Fotos locales (solo en el equipo del profesor):

```sh
python3 scripts/derivar_fotos.py && FIM_FOTOS_LOCALES=1 quarto render
```

**Qué comprueba cada herramienta:**

- **`check_site.py`:** HTML, recursos locales, destinos y fragmentos de
  enlaces; que no haya `privado/` ni `planificacion/` en el sitio; que no
  haya JPEG con metadatos, originales FOT-xx ni derivados en un render no
  local; que el texto visible (incluidos alternativas, `aria-label` y
  `<title>`/`<desc>` de los SVG) no muestre «ADR-0xx» ni «§n». No comprueba
  webs externas.
- **`revisar_componentes.mjs`:** ejecuta JavaScript en Chrome real y prueba
  teclado, accesibilidad, consola y recursos externos.
- **CI:** `.github/workflows/pruebas.yml` repite todo en cada push, sin
  desplegar. Tras cambios visuales, revisar
en navegador a anchuras móvil y escritorio, teclado y consola. Con JavaScript
propio: sintaxis con Node, tests y consola del navegador. Con código docente:
pruebas numéricas de equilibrio, energía, contorno, casos límite y contraste
independiente, con tolerancias justificadas. Tests de infraestructura y
científicos separados.

## Trabajo paralelo y oleadas

- **Organización actual:** oleadas (Plan Maestro §8), coordinadas en
  `planificacion/oleada-1.md` (contratos, propietarios, hitos y tablero).
  - Una sesión coordinadora integra y no escribe capítulos.
  - Cada línea de producción trabaja en su worktree y su rama.
- **Push centralizados en la Coordinadora** (decisión del profesor del
  2026-12-03).
  - Las líneas hacen commit en su rama, solo cuando se pide, y no hacen
    push.
  - Al terminar, avisan a la Coordinadora con la rama y el hash.
  - La Coordinadora comprueba el commit, hace el push y abre o actualiza el
    PR.
  - Si su configuración de permisos no le permite el push, prepara la orden
    exacta y la ejecuta el profesor. Nadie cambia los permisos salvo el
    profesor.
- **Propietario único por fichero.** Los compartidos (`_quarto.yml`,
  `_versiones.yml`, `temario.toml`, `_extensions/fim/`, `assets/css/`,
  `AGENTS.md`, `planificacion/`) solo los escribe la coordinadora; las
  líneas **proponen, no escriben**. `FIM.jl` solo lo escribe la línea
  Núcleo.
- **Subagentes de revisión** (`.claude/agents/`):
  - `revisor-cientifico`: solo lectura, informe de hallazgos;
  - `verificador-tecnico`: ejecuta la batería, no edita.
- **Lo que no implica revisión docente:** sus informes y la CI en verde.
  Solo el profesor aprueba el contenido y las fusiones en `main`.

## Git, publicación y licencias

- Repositorio **público** por decisión del propietario; esto no autoriza
  publicar apuntes privados, datos personales ni material de terceros.
- Rama principal `main`. Commits pequeños y descriptivos, **solo cuando se
  soliciten**. No sobrescribir trabajo ni reescribir historia.
- No hacer push, publicar, activar workflows ni desplegar sin autorización
  expresa. Los push los centraliza la Coordinadora (véase «Trabajo paralelo
  y oleadas»).
- **GitHub Pages está activado** desde el 2026-11-28, por autorización expresa
  del profesor: <https://me1catrr.github.io/fim/>.
  - Origen: GitHub Actions; variable `ENABLE_PAGES = true`.
  - `.github/workflows/publish.yml` solo admite ejecución manual desde `main`,
    repite toda la batería y valida el sitio antes de desplegar.
  - Cada publicación nueva requiere autorización expresa: no lanzar el
    workflow por iniciativa propia ni quitar sus condiciones.
  - Para dejar de publicar: `ENABLE_PAGES = false` (no retira el sitio ya
    publicado; para eso, desactivar Pages en Settings).
- `main` está protegida (ruleset «Proteger main»): PR obligatorio y CI en
  verde; sin force-push ni borrado (`planificacion/proteccion-main.md`).
- Licencias **confirmadas por el propietario (2026-11-28)**:
  - `LICENSE`: MIT para el código propio (Julia, Python, JavaScript/TypeScript,
    Lua, Lean 4).
  - `LICENSE-CONTENIDO`: CC BY-SA 4.0 para textos, ejercicios y figuras
    originales.
  - `CITATION.cff`: datos de cita.
  - Los datos y documentos de terceros conservan su licencia o sus derechos.
    Las fotografías FOT-xx quedan excluidas.
  - Antes de incorporar material reutilizado, verificar su procedencia y
    licencia en `planificacion/procedencia.md`. Revisar por separado código,
    texto, figuras y datos.
- No versionar `_book/`, cachés, entornos, secretos ni documentos privados.
