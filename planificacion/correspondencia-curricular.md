# Correspondencia curricular

Fase 0 · 2026-11-27, ampliada el 2026-11-28 · Estado: **completa con las cinco
guías**, incluida la de FIM (655002, §2 bis). Fuente: guías docentes del curso
2026/27 copiadas por el profesor en
`privado/` (no versionada ni publicada). Aquí solo se **resumen**: no se
reproducen textos extensos ni datos personales del profesorado.

## 1. Asignaturas implicadas

| Código | Asignatura | Titulación · curso · cuatrimestre | ECTS | Presencial / no presencial | Guía (actualización) | Papel respecto a FIM · Bloque III |
|:--|:--|:--|--:|:--|:--|:--|
| 280002 | Elasticidad y Resistencia de Materiales I (ERM-I) | Grado en Ingeniería Mecánica · 2.º · 1.er cuatr. | 6 | 60 h / 90 h | Sí (04/05/2026) | Formación previa común del alumnado (confirmado por el profesor, §2, hallazgo 1) |
| 280003 | Elasticidad y Resistencia de Materiales II (ERM-II) | Grado en Ingeniería Mecánica · 2.º · 2.º cuatr. | 6 | 60 h / 90 h | Sí (17/06/2026) | Contenidos esenciales que aporta la nivelación |
| 101251 | Cálculo y Diseño de Estructuras (CDE) | Grado en Ingeniería Mecánica · 3.º · 2.º cuatr. | 6 | 60 h / 90 h | Sí (29/04/2026) | Contenidos esenciales que aporta la nivelación |
| 655013 | Cálculo Avanzado de Estructuras (CAE) | Máster en Ingeniería Industrial · 1.er curso | 5 | 50 h / 75 h | Sí (30/04/2026) | Asignatura de destino |
| 655002 | Fundamentos de Ingeniería Mecánica (FIM) | Máster en Ingeniería Industrial · 1.er curso (1.er cuatr., según la guía de CAE) | 5 (tres bloques) | 50 h / 75 h (toda la asignatura) | Sí (28/04/2026) | La propia asignatura; el bloque estructural es uno de sus tres bloques (§2 bis) |

Las cinco guías tienen la misma presencialidad: **40 %**, es decir, 1 h
presencial por cada 1,5 h no presenciales.

## 2 bis. Guía de FIM (655002): hallazgos

1. **Numeración y nombre del bloque.** La guía organiza FIM en tres bloques:
   - Bloque I: Termodinámica y Mecánica de Fluidos;
   - Bloque II: Fundamentos de Máquinas y Motores Térmicos, con tensiones y
     criterios de fallo estático y por fatiga;
   - **Bloque III: Fundamentos de Ingeniería Estructural.**

   Hasta el 2026-11-28 el Plan, `AGENTS.md`, la portada y el README llamaban
   al bloque estructural «Bloque II · Mecánica de los Medios Continuos».
   **Decisión del profesor (2026-11-28):** se adopta la denominación oficial
   (decisión 7 de §7). En consecuencia, el antiguo «Bloque I» de este
   documento, el de tensiones, criterios de fallo y fatiga, es el **Bloque
   II (Máquinas)** de la guía.
2. **Programa oficial del bloque estructural:**
   - fundamentos de cálculo de estructuras;
   - tipologías estructurales;
   - método de la flexibilidad;
   - método de la rigidez.

   Prácticas: casos de aplicación de los métodos matriciales.

   La guía presenta el bloque como base para el estudio posterior del MEF y
   destaca el **método de la rigidez** y las herramientas computacionales.
   Así:
   - F02, F03 y F04 encajan de lleno con el programa;
   - **F01** (Elasticidad y MMC) y **F05** (introducción al MEF) van más allá
     de su letra. F01 se justifica por la competencia COM01 de la guía (que
     cita la mecánica de medios continuos) y F05 por el enlace con CAE.
   - Las **tipologías estructurales** no aparecen como tal en el Plan:
     encajan en F02 («modelos estructurales») y en F00/E00 (tipologías del
     colector).

   Decisión 8.
3. **Evaluación del bloque estructural.** No tiene examen. Se evalúa con
   «medios de ejecución práctica» (16 %) y «medios orales» (17 %), es decir,
   **un tercio de la nota final**. Ambos se basan en programar el estudio de
   casos y resolver problemas, con evaluación continua en clase y una nota
   mínima de 5 en cada instrumento. Encaja con:
   - el informe acumulativo E00–E05;
   - la programación guiada «Durante»;
   - las autoevaluaciones.

   **El Plan debe asociar explícitamente cada entregable a esos dos
   instrumentos** (decisión 9).
4. **Metodología oficial.** Las actividades de exposición son
   **presentaciones del alumnado de trabajos en grupo**, y hay actividades
   dirigidas en grupos medianos. El Plan prevé un informe individual: hay que
   decidir si E05, o parte del informe, se hace y se presenta en grupo
   (decisión 10).
5. **Carga.** La guía da la carga de toda la asignatura (5 ECTS: 50 h
   presenciales y 75 h no presenciales), no la de cada bloque.
   - Con 20 h presenciales para el bloque estructural (5 × 4 h), la
     presencialidad del 40 % implica **30 h no presenciales**.
   - Un reparto en tercios iguales daría unas 16,7 h + 25 h.

   Decisión 6.
6. **Recomendaciones de la guía.** Repasar álgebra matricial (operaciones,
   sistemas lineales, vectores) y familiarizarse con herramientas de
   programación. F00 ya lo cubre: diagnóstico y entorno Julia.
7. **IA.** Se permite como apoyo responsable, crítico y transparente, con
   declaración de uso (mismo criterio que ERM-II). Encaja con el registro de
   uso de IA de los laboratorios.
8. **Bibliografía de interés para el bloque.** Cervera y Blanco (UPC/CIMNE)
   tienen textos de Resistencia de Materiales, Mecánica de Estructuras y
   Análisis Matricial, varios en acceso abierto según la guía.
   - Son **candidatos para fijar el convenio de M y V** (ADR-010) y como
     bibliografía del libro.
   - Su convenio y su disponibilidad **no se han verificado**.

## 2. Hallazgos que afectan al Plan Maestro

1. **ERM-I, ERM-II y CDE pertenecen al Grado en Ingeniería Mecánica.** Por eso
   se preguntó qué asignatura previa había cursado el alumnado de
   Electricidad y Electrónica.
   - **Decisión del profesor (2026-11-28):** el alumnado ha cursado **ERM-I
     (280002)**.
   - **Previos de F00:** el temario de ERM-I (§3) es la referencia del
     diagnóstico y la recuperación, junto con el Bloque II (Máquinas).
   - **Lo que ERM-I no incluye** (su torsión se limita a secciones
     circulares):
     - elasticidad tridimensional;
     - teoremas energéticos;
     - flexión hiperestática;
     - torsión no circular;
     - pandeo.
2. **CAE confirma el papel de FIM.** Su guía recomienda haber cursado
   «Fundamentos de Ingeniería Mecánica» (1.er cuatrimestre) a quienes vienen
   de eléctrica, electrónica u otras titulaciones sin base de cálculo de
   estructuras. Además pide:
   - conocimientos de MATLAB;
   - lectura en inglés (B1, mejor B2);
   - Resistencia de Materiales, Cálculo de Estructuras y cálculo numérico.

   **Decisión del profesor (2026-11-28):** el bloque estructural no enseña MATLAB.
   - Julia es el único lenguaje docente.
   - El código en MATLAB, Python u otros lenguajes (CALFEM incluido) sirve de
     documentación y se adapta a Julia cuando hace falta (ADR-001).
   - La tabla de correspondencia con CALFEM (ADR-011) ayudará a reconocer
     después los mismos pasos en el código MATLAB de CAE.
3. **CAE emplea clase invertida.** La organización Antes · Durante · Después
   del Plan prepara al alumnado para esa metodología.
4. **CAE se apoya en el método directo de rigidez como fundamento del MEF.** Su
   guía lo indica expresamente. Esto confirma la prioridad de F04.
5. **Programación e IA en ERM-II.** La guía de ERM-II:
   - recomienda conocimientos básicos de programación (cita Python como
     ejemplo);
   - permite la IA como apoyo, siempre que se use de forma responsable,
     crítica y transparente y se declare su uso.

   Encaja con el registro de uso de IA de los laboratorios de FIM.
6. **Carga autónoma subestimada en el Plan.** Con la presencialidad del 40 %,
   a 20 h presenciales les corresponden **30 h no presenciales**, no las
   ≈ 21,6 h estimadas. La guía de FIM tiene la misma presencialidad y el
   profesor lo confirmó el 2026-11-28 (§6).
7. **Convenio de signos.** El tema 3 de ERM-I trata los criterios de signos
   de los esfuerzos en vigas, pero la guía no los detalla. ADR-010 sigue
   necesitando los apuntes de ERM-I/ERM-II o su bibliografía básica:
   - ERM-I: Beer y Johnston; Vázquez.
   - ERM-II: Rodríguez-Avial.

## 3. Temario de referencia (resumen)

- **ERM-I (280002).**
  - Equilibrio y enlaces, incluido el grado de hiperestaticidad.
  - Esfuerzos internos y sus diagramas, con criterio de signos.
  - Estructuras articuladas.
  - Tensión y deformación; criterios de resistencia.
  - Tracción y compresión, también en estructuras hiperestáticas.
  - Flexión de secciones simétricas, incluida la ecuación de la elástica.
  - Torsión de secciones circulares.
  - Flexión compuesta y asimétrica.
  - Seis prácticas de laboratorio: reacciones, esfuerzos, armaduras,
    tracción, y deformaciones y tensiones en flexión.
- **ERM-II (280003).**
  - *Parte I, Elasticidad:* tensiones en el espacio y en el plano;
    deformación; relaciones tensión–deformación; teoremas energéticos;
    criterios de agotamiento.
  - *Parte II, Resistencia de Materiales:* tensiones normales; tensiones
    tangenciales en flexión; deformaciones en flexión; flexión hiperestática;
    torsión uniforme; pandeo; acciones combinadas.
  - Prácticas: viga continua hiperestática, torsión de secciones no
    circulares, depósito de pared delgada y pandeo.
- **CDE (101251).**
  - **T1 · Introducción al cálculo de estructuras:** hiperestatismo y
    traslacionalidad, simetría, movimientos impuestos, métodos de cálculo y
    acciones del CTE.
  - **T2 · Trabajo y energía:** reciprocidad, trabajos virtuales, fuerza
    unidad, Castigliano y apoyos elásticos.
  - **T3 · Método de flexibilidad:** trabajo mínimo, ecuación de los tres
    momentos, arcos, anillos, pórticos y pórticos con tirantes.
  - **T4 · Método de equilibrio:** ecuación de los tres giros y pórticos
    traslacionales e intraslacionales.
  - **T5 · Método matricial de rigidez:**
    - matriz elemental y global y ensamblaje;
    - numeración de nudos;
    - movimientos prescritos en ejes globales y locales;
    - apoyos elásticos;
    - articulaciones;
    - pórticos, emparrillados y estructuras espaciales.
  - **T6 · Introducción al MEF:** formulación débil, Rayleigh–Ritz, residuos
    ponderados, funciones de forma e integración de Gauss–Legendre.
  - Prácticas con ordenador obligatorias.
- **CAE (655013).**
  - **Fundamentos:** conceptos previos y básicos del MEF.
  - **Estructuras de barras:** articuladas y reticuladas.
  - **Estructuras 2D y 3D.**
  - **Placas y estructuras axisimétricas.**
  - **Conceptos avanzados:** formulación isoparamétrica y cálculo dinámico.
  - Prácticas de aula, de MATLAB y de software comercial.

## 4. Matriz de correspondencia por temas

Leyenda:

- **P**: conocimiento previo (Bloque II de FIM, Máquinas, o ERM-I); se repasa en F00 o en
  «Antes».
- **B**: núcleo del Bloque III (Durante y Después).
- **C**: profundización voluntaria.
- **—**: fuera del alcance del Bloque III.

### ERM-II (280003) → Bloque III

| Tema de ERM-II | Unidad FIM | Trato | Observaciones |
|:--|:--|:--|:--|
| T1 Tensiones en el espacio · T2 Estado plano | F00, Antes de F01 | P | Bloque II (Máquinas). Mohr solo como verificación |
| T3 Análisis de la deformación | F01 | B | Núcleo de F01 |
| T4 Relación tensión–deformación | F01 | B | Forma tensorial (Lamé) y energética |
| T5 Teoremas energéticos | F02 | B | También en CDE T2 |
| T6 Criterios de agotamiento | — | P | Bloque II (Máquinas). Se citan en E05 si procede |
| T7 Tensiones normales · T13 Acciones combinadas | F00 | P | ERM-I T6, T7 y T9; Bloque II (Máquinas) |
| T8 Tensiones tangenciales en flexión | — / C | P | ERM-I 7.3. Útil para las secciones de pared delgada de los brazos |
| T9 Deformaciones en flexión | F02 | B | Elástica y métodos energéticos |
| T10 Flexión hiperestática | F03 | B | La práctica de viga continua coincide con B-12 |
| T11 Torsión uniforme (secciones no circulares) | — | — (dato) | **Decisión del profesor (2026-11-28): no se profundiza.** J del tubo de torsión se da como dato de sección y k_φ ≈ GJ/ℓ como hipótesis docente (especificación §7) |
| T12 Pandeo | F05 (C) | C | **Decisión del profesor (2026-11-28): solo profundización voluntaria** (Euler, H-05; autovalores). No computa en la carga |

### CDE (101251) → Bloque III

| Tema de CDE | Unidad FIM | Trato | Observaciones |
|:--|:--|:--|:--|
| T1 Equilibrio, compatibilidad, superposición, hiperestatismo | F02, F03 | B | Grado de traslacionalidad → GDL en F04 |
| T1 Simetría y antisimetría | F03 | C | Útil para la estructura transversal simétrica del colector |
| T1 Acciones del CTE | Especificación §8 | B (dato) | Viento idealizado; fuente pendiente (zona eólica) |
| T2 Trabajos virtuales, fuerza unidad, Castigliano | F02 | B | — |
| T2 Reciprocidad (Maxwell–Betti) | F02/F03 | C | Lean, profundización |
| T2 Energía potencial total | F02 → F05 | B | Puente hacia la formulación débil |
| T3 Flexibilidad, trabajo mínimo, apoyos elásticos | F03 | B | E03 y B-13 (pórtico con tirante) |
| T3 Tres momentos, arcos, anillos | — / C | C | No imprescindible para el colector |
| T4 Método de equilibrio (tres giros, traslacionalidad) | F03 (introducción) → F04 | B (breve) | Se absorbe en el método directo de rigidez |
| T5 Matriz elemental, transformación, ensamblaje, contorno, reacciones y esfuerzos | F04 | B | Núcleo prioritario |
| T5 Apoyos elásticos | F04 | B | Muelle k_φ de E04 |
| T5 Movimientos prescritos en ejes locales | F04 | C | Apoyos inclinados |
| T5 Articulaciones internas | F04 | C / Después | Liberación de GDL o condensación |
| T5 Numeración óptima | F04 | C | Matrices dispersas y ancho de banda |
| T5 Emparrillados y estructuras espaciales | — / C | C | `rigidez_viga3d` solo como profundización |
| T6 Formulación débil, Rayleigh–Ritz, funciones de forma | F05 | B | Rayleigh–Ritz también como profundización de F02 |
| T6 Residuos ponderados (Galerkin) e integración de Gauss–Legendre | F05 | B | **Decisión del profesor (2026-11-28):** Galerkin en «Durante», derivado de los trabajos virtuales de F02; Gauss–Legendre en «Después». Sin ampliar la sesión |

### Bloque III → CAE (655013)

| Unidad FIM | Prepara | Tema de CAE |
|:--|:--|:--|
| F01 | Problema de contorno y energía de deformación | Conceptos previos y básicos |
| F02, F03 | Trabajos virtuales; dualidad flexibilidad–rigidez | Fundamentos del MEF |
| F04 | Método directo de rigidez en barras, vigas y pórticos | Barras y estructuras articuladas; vigas y estructuras reticuladas |
| F05 | Funciones de forma, formulación débil (Galerkin), integración de Gauss–Legendre, convergencia | Fundamentos del MEF; CST (profundización) como avance de estructuras 2D |
| — | — | 3D, placas, axisimetría, isoparamétricos y dinámica: propios de CAE |

## 5. Competencias declaradas en las guías

Las guías enumeran competencias, no resultados de aprendizaje detallados:

- **ERM-I:** principios de la resistencia de materiales y su utilización.
- **ERM-II:** fundamentos de elasticidad y resistencia de materiales
  aplicados a sólidos reales.
- **CDE:**
  - cálculo y diseño de estructuras y construcciones industriales;
  - habilidades de aprendizaje autónomo.
- **CAE:**
  - cálculo y diseño de estructuras;
  - conocimientos científicos de la ingeniería, citando expresamente la
    **mecánica de medios continuos** y los métodos numéricos;
  - resolución de problemas en entornos nuevos;
  - aprendizaje autodirigido.

El subtítulo editorial del bloque («Del sólido deformable al MEF») y F01 se
apoyan en la competencia de CAE y de FIM que cita la mecánica de medios
continuos.

En todas las guías aparece además el **uso de las TIC**, que en FIM se
concreta en Julia, Quarto y la verificación numérica.

La **guía de FIM (655002)** tampoco detalla resultados de aprendizaje por
bloque. Sus competencias relevantes para el bloque estructural son las mismas
de cálculo y diseño de estructuras que exige CAE, la de conocimientos
científicos (que cita la mecánica de medios continuos) y la de aprendizaje
autónomo. Así, CAE y FIM comparten competencias estructurales y el bloque
prepara directamente para CAE. Los objetivos observables de cada capítulo se
redactarán sobre esas competencias.

## 6. Carga de trabajo

| Concepto | Estimación inicial del Plan | **Carga confirmada (2026-11-28)** | Guía de FIM (toda la asignatura) |
|:--|:--|:--|:--|
| Presencial | 20 h (5 × 240 min) | **20 h** | 50 h (tres bloques) |
| F00 | ≈ 3 h | 3 h | — |
| Preparación antes de cada sesión | 25 min × 5 (≈ 2,1 h) | 30 min × 5 = 2 h 30 min | — |
| Trabajo posterior F01–F05 | 2,5 + 3 + 3 + 4 + 4 = 16,5 h | 3,5 + 4,5 + 4,5 + 6 + 6 = 24,5 h | — |
| **No presencial total** | ≈ 21,6 h | **30 h** | 75 h (tres bloques) |
| **Total** | ≈ 41,6 h | **50 h** (2 ECTS a 25 h/ECTS) | 125 h (5 ECTS) |

**Decisión del profesor (2026-11-28):** el bloque tiene 20 h presenciales y
30 h autónomas, según la presencialidad del 40 % de la guía de FIM. Las
≈ 8,4 h añadidas no tocan el núcleo presencial. Se reparten así:

- **Preparación previa:** 30 min por sesión.
- **Trabajo posterior:**
  - F01: +1 h;
  - F02 y F03: +1 h 30 min cada uno;
  - F04 y F05: +2 h cada uno.
- **Destino de esas horas:**
  - redactar las secciones E01–E05 del informe, que son instrumento de
    evaluación (§2 bis, hallazgo 3);
  - comparar métodos y configuraciones;
  - en F05, Gauss–Legendre (CDE T6).

El reparto por capítulo es orientativo y se revisará al desarrollar cada
capítulo.

## 7. Decisiones que se proponen al profesor

1. ~~Procedencia del alumnado~~ (hallazgo 1). **Resuelta el 2026-11-28:** el
   alumnado ha cursado ERM-I (280002).
2. ~~Torsión uniforme~~ (ERM-II T11). **Resuelta el 2026-11-28:** no se
   profundiza en la torsión.
   - J se da como dato de sección.
   - k_φ ≈ GJ/ℓ se presenta como hipótesis docente: el giro del nudo central
     se modela como un muelle cuya rigidez se toma como dato.
   - No hay caja ni desarrollo de torsión de secciones no circulares.
3. ~~Galerkin y Gauss–Legendre en F05~~ (CDE T6). **Resuelta el 2026-11-28,
   según la propuesta:**
   - Galerkin en «Durante» de F05, como continuación de los trabajos
     virtuales de F02;
   - integración de Gauss–Legendre en el trabajo posterior de F05;
   - la sesión no se amplía.
4. ~~Pandeo~~ (ERM-II T12). **Resuelta el 2026-11-28:** solo profundización
   voluntaria en «Para profundizar» de F05. No computa en la carga.
5. ~~Puente MATLAB/Octave~~ (CAE). **Resuelta el 2026-11-28:** no hay puente
   específico. Julia es el único lenguaje docente; el código MATLAB, Python
   o similar es documentación y se adapta a Julia si hace falta (ADR-001,
   revisado).
6. ~~Horas del bloque y carga autónoma~~. **Resuelta el 2026-11-28:**
   20 h presenciales y 30 h autónomas (reparto en §6).
7. ~~Numeración y nombre del bloque~~. **Resuelta el 2026-11-28:** se adopta
   «Bloque III · Fundamentos de Ingeniería Estructural», como en la guía, con
   el subtítulo editorial «Del sólido deformable al Método de los Elementos
   Finitos». Renombrados el Plan, `AGENTS.md`, la portada, `_quarto.yml`, el
   README y estos documentos.
8. ~~Alcance frente al programa oficial~~. **Resuelta el 2026-11-28:** se
   mantienen F01 (Elasticidad y Medio Continuo) y F05 (introducción al MEF),
   aunque amplían la letra del programa. Las tipologías estructurales del
   programa oficial pasan a figurar de forma explícita:
   - en F02 «Durante»: celosías, vigas, pórticos y las del colector;
   - en F00: introducción al proyecto y a sus tipologías.

   Plan §1 actualizado.
9. ~~Evaluación~~. **Resuelta el 2026-11-28:**
   - Las secciones E00–E05 del informe son los **medios de ejecución
     práctica** (16 %).
   - Su presentación y defensa en clase son los **medios orales** (17 %):
     tramo «Verificación, interpretación y presentación del trabajo
     posterior» de cada sesión.
   - Nota mínima 5 en cada instrumento.
   - Plan §1 y §3 y `AGENTS.md` actualizados.
10. ~~Trabajo en grupo~~. **Resuelta el 2026-11-28:** **solo E05** se hace y
    se presenta en grupo; E00–E04 son individuales.
    - En la defensa se pregunta a cada integrante, para asegurar la autoría y
      la comprensión individuales.
    - El tamaño de los grupos lo fija el profesor.

## 8. Pendiente

- Ninguna decisión de §7 pendiente: las 1–10 están resueltas.
- Apuntes o bibliografía de ERM-I/ERM-II para fijar el convenio de M y V
  (ADR-010).
