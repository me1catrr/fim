# Correspondencia curricular

Fase 0 · 2026-11-27 · Estado: **completada con cuatro guías; falta la guía de
FIM**. Fuente: guías docentes del curso 2026/27 copiadas por el profesor en
`privado/` (no versionada ni publicada). Aquí solo se **resumen**: no se
reproducen textos extensos ni datos personales del profesorado.

## 1. Asignaturas implicadas

| Código | Asignatura | Titulación · curso · cuatrimestre | ECTS | Presencial / no presencial | Guía (actualización) | Papel respecto a FIM · Bloque II |
|:--|:--|:--|--:|:--|:--|:--|
| 280002 | Elasticidad y Resistencia de Materiales I (ERM-I) | Grado en Ingeniería Mecánica · 2.º · 1.er cuatr. | 6 | 60 h / 90 h | Sí (04/05/2026) | Formación previa común del alumnado (confirmado por el profesor, §2, hallazgo 1) |
| 280003 | Elasticidad y Resistencia de Materiales II (ERM-II) | Grado en Ingeniería Mecánica · 2.º · 2.º cuatr. | 6 | 60 h / 90 h | Sí (17/06/2026) | Contenidos esenciales que aporta la nivelación |
| 101251 | Cálculo y Diseño de Estructuras (CDE) | Grado en Ingeniería Mecánica · 3.º · 2.º cuatr. | 6 | 60 h / 90 h | Sí (29/04/2026) | Contenidos esenciales que aporta la nivelación |
| 655013 | Cálculo Avanzado de Estructuras (CAE) | Máster en Ingeniería Industrial · 1.er curso | 5 | 50 h / 75 h | Sí (30/04/2026) | Asignatura de destino |
| — | Fundamentos de Ingeniería Mecánica (FIM) | Máster en Ingeniería Industrial · 1.er cuatr. (según la guía de CAE) | — | — | **No** | Carga y resultados de aprendizaje oficiales del Bloque II |

Las cuatro guías tienen la misma presencialidad: **40 %**, es decir, 1 h
presencial por cada 1,5 h no presenciales.

## 2. Hallazgos que afectan al Plan Maestro

1. **ERM-I, ERM-II y CDE pertenecen al Grado en Ingeniería Mecánica.** Por eso
   se preguntó qué asignatura previa había cursado el alumnado de
   Electricidad y Electrónica.
   - **Decisión del profesor (2026-11-28):** el alumnado ha cursado **ERM-I
     (280002)**.
   - **Previos de F00:** el temario de ERM-I (§3) es la referencia del
     diagnóstico y la recuperación, junto con el Bloque I.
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

   **Decisión del profesor (2026-11-28):** el Bloque II no enseña MATLAB.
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
6. **Carga autónoma probablemente subestimada.** Si FIM sigue la misma
   presencialidad del 40 %, a 20 h presenciales les corresponden **30 h no
   presenciales**, no las ≈ 21,6 h estimadas (ver §6). Es una inferencia y
   no se confirmará sin la guía de FIM.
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

- **P**: conocimiento previo (Bloque I o ERM-I); se repasa en F00 o en
  «Antes».
- **B**: núcleo del Bloque II (Durante y Después).
- **C**: profundización voluntaria.
- **—**: fuera del alcance del Bloque II.

### ERM-II (280003) → Bloque II

| Tema de ERM-II | Unidad FIM | Trato | Observaciones |
|:--|:--|:--|:--|
| T1 Tensiones en el espacio · T2 Estado plano | F00, Antes de F01 | P | Bloque I. Mohr solo como verificación |
| T3 Análisis de la deformación | F01 | B | Núcleo de F01 |
| T4 Relación tensión–deformación | F01 | B | Forma tensorial (Lamé) y energética |
| T5 Teoremas energéticos | F02 | B | También en CDE T2 |
| T6 Criterios de agotamiento | — | P | Bloque I. Se citan en E05 si procede |
| T7 Tensiones normales · T13 Acciones combinadas | F00 | P | ERM-I T6, T7 y T9; Bloque I |
| T8 Tensiones tangenciales en flexión | — / C | P | ERM-I 7.3. Útil para las secciones de pared delgada de los brazos |
| T9 Deformaciones en flexión | F02 | B | Elástica y métodos energéticos |
| T10 Flexión hiperestática | F03 | B | La práctica de viga continua coincide con B-12 |
| T11 Torsión uniforme (secciones no circulares) | — | — (dato) | **Decisión del profesor (2026-11-28): no se profundiza.** J del tubo de torsión se da como dato de sección y k_φ ≈ GJ/ℓ como hipótesis docente (especificación §7) |
| T12 Pandeo | F05 (C) | C | **Decisión del profesor (2026-11-28): solo profundización voluntaria** (Euler, H-05; autovalores). No computa en la carga |

### CDE (101251) → Bloque II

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

### Bloque II → CAE (655013)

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

El título del Bloque II se corresponde directamente con la competencia de CAE
que cita la mecánica de medios continuos.

En todas las guías aparece además el **uso de las TIC**, que en FIM se
concreta en Julia, Quarto y la verificación numérica. Los **resultados de
aprendizaje oficiales del Bloque II** saldrán de la guía de FIM; hasta
entonces rigen los objetivos del Plan Maestro (§1).

## 6. Carga de trabajo

| Concepto | Plan Maestro | Pauta del 40 % (inferida) | Valor oficial |
|:--|:--|:--|:--|
| Presencial | 20 h (5 × 240 min) | 20 h | Pendiente (guía de FIM) |
| F00 | ≈ 3 h | — | — |
| Preparación antes de cada sesión | ≈ 2,1 h | — | — |
| Trabajo posterior F01–F05 | 16,5 h | — | — |
| **No presencial total** | **≈ 21,6 h** | **30 h** | **Pendiente** |
| **Total** | **≈ 41,6 h** | **50 h** (= 2 ECTS a 25 h/ECTS) | Pendiente |

Si la guía de FIM confirma la pauta del 40 %, faltan unas **8,4 h** de
trabajo autónomo. Según la regla del Plan, se ajustaría el **trabajo
posterior** y no el núcleo presencial. Una posibilidad es repartirlas entre
F02–F05, por ejemplo asignando a «Después»:

- el informe E0x;
- Gauss–Legendre (CDE T6, ya asignado al trabajo posterior de F05).

**No se modifica el Plan hasta disponer de la guía de FIM.**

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
6. **Carga autónoma**: esperar la guía de FIM (30 h si sigue la pauta del
   40 %).

## 8. Pendiente

- Guía de FIM en `privado/`: créditos del Bloque II, horas no presenciales y
  resultados de aprendizaje.
- Decisión 6 de §7 (carga autónoma), que depende de la guía de FIM. Las
  decisiones 1–5 están resueltas.
- Apuntes o bibliografía de ERM-I/ERM-II para fijar el convenio de M y V
  (ADR-010).
