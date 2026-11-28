# ADR-014 · Política gráfica híbrida: SVG, TikZ, FigureLabs y JS + SVG

- **Estado:** Aceptada (2026-11-28).
  - El profesor aprueba la estrategia híbrida tras revisar el prototipo P06.
  - Sus mejoras (puntos 1–8 de la decisión del profesor) se recogen abajo.
  - P06 ha cumplido su objetivo: no se compara más; se pasa a producir
    figuras docentes reales, con F01 como referencia.

## Contexto

El profesor quiere que FIM tenga una identidad visual y didáctica coherente,
desde la portada hasta el último ejercicio, combinando:

- el rigor de un manual universitario de Mecánica;
- la interactividad de un laboratorio computacional;
- la calidad visual de una publicación científica moderna.

El diseño visual forma parte de la enseñanza de la mecánica, no es un adorno
final. Ningún bloque conceptual importante debería ser solo texto y
ecuaciones.

**Directiva del 2026-11-28:** todas las sesiones, secciones y subsecciones,
de teoría y de prácticas, deben tener la mayor cantidad posible de figuras y
gráficos explicativos. El límite lo pone la función didáctica, no la
cantidad: no se admiten figuras decorativas.

**Prototipo P06 (2026-11-28).** Se dibujó la misma figura, la roseta
extensométrica de E01 con los ejes de ADR-012, de tres maneras (fuentes en
`pruebas/p06/`):

| | SVG propio | TikZ → SVG | FigureLabs |
|:--|:--|:--|:--|
| Geometría, ángulos y ejes | Exactos, controlados por coordenadas | Exactos | **Errores:** las galgas no parten de un punto común, el arco de 45° no nace en el vértice y un rótulo está duplicado |
| Tipografía matemática | Correcta (texto del sistema) | La mejor (LaTeX) | Buena |
| Modo claro y oscuro | Sí: tokens `--fim-*` en el SVG en línea | No: colores fijos y fondo claro propio | No: imagen fija |
| Accesibilidad | `title`/`desc`, `role="img"` | Texto alternativo en `<img>` | Texto alternativo en `<img>` |
| Edición y reproducibilidad | Fuente editable en el repositorio | Fuente `.tex` más SVG generado | Prompt; resultado no determinista y no editable en el repositorio |
| Peso | 3 kB | 54 kB | JPEG de 1264×848 |
| Atractivo visual | Bueno, sobrio | Clásico de libro | El más vistoso |

**Valoración del profesor tras ver P06:**

- **SVG propio:** tecnología principal. Hay que ampliar el tamaño de la
  figura frente al texto, porque los símbolos y los ángulos quedan demasiado
  pequeños, y añadir interactividad (orientación de las galgas).
- **TikZ:** se mantiene para esquemas matemáticos. Hay que resolver el fondo
  blanco con un SVG transparente y colores parametrizables.
- **FigureLabs:** no sirve para geometría mecánica de referencia. Útil para,
  por ejemplo, una roseta instalada sobre una estructura real, mientras el
  SVG da la geometría exacta.

## Decisión

Estrategia **híbrida**. SVG propio es la base técnica, TikZ la herramienta
matemática y FigureLabs el recurso visual y divulgativo. No son alternativas
excluyentes: cada figura usa la tecnología que mejor sirve a su finalidad.

| Familia | Tecnología | Regla |
|:--|:--|:--|
| Esquemas mecánicos: barras, vigas, pórticos, rosetas, elementos diferenciales, apoyos, cargas, cotas | **SVG propio** | Obligatorio cuando la figura fija geometría, signos o condiciones de contorno. Preferiblemente interactivo cuando ayude |
| Diagramas de esfuerzos (N, V, M) y figuras de ejercicios y autoevaluación | **SVG propio** (o TikZ) | Nunca FigureLabs. Se verifican frente a ADR-010 y ADR-012 |
| Diagramas matemáticos y científicos: tensores, matrices, deducciones, esquemas tipográficamente densos | **TikZ** | Se versionan el `.tex` y el SVG generado. Fondo transparente y colores adaptables al tema, a investigar en la primera entrega. Sin dependencias durante la consulta |
| Simulaciones: el alumnado cambia parámetros, predice y comprueba | **JS + SVG** (o OJS) | Predecir → experimentar → interpretar; alternativa sin JavaScript; ADR-013 |
| Portada, ilustraciones conceptuales, aplicaciones industriales, reconstrucciones históricas, infografías | **FigureLabs** (o SVG) | Solo donde aporte riqueza visual real. Revisión científica obligatoria. Nunca como referencia geométrica o numérica sin reconstruirla y validarla. Se rotula como ilustración generada con IA |

**Reglas comunes:**

- **Lenguaje gráfico único:**
  - tokens `--fim-*` y trazos, flechas, rótulos y colores semánticos
    comunes (carga, reacción, desplazamiento, esfuerzo);
  - un conjunto pequeño de componentes reutilizables en `_extensions/fim/`
    y `assets/`.
- **Escala tipográfica:** símbolos, ángulos, cotas y rótulos legibles en
  escritorio y en móvil (375 px). La figura ocupa el ancho de la columna y
  los rótulos no bajan del tamaño del texto secundario del libro.
- **Dos niveles de detalle** (a estudiar en los componentes interactivos):
  - **vista conceptual**, con lo imprescindible: fuerzas, deformaciones y
    elementos;
  - **vista técnica**, que añade ejes, cotas, nomenclatura, signos y
    parámetros.

  Sin JavaScript se muestra la vista técnica completa.
- **Accesibilidad:**
  - texto alternativo o `title`/`desc` en cada figura;
  - contraste AA y modo claro y oscuro;
  - la información nunca depende solo del color.
- **Fuentes y procedencia:**
  - la fuente editable de cada figura se conserva en el repositorio (SVG,
    `.tex` o el prompt de FigureLabs);
  - se registran procedencia, licencia y método de generación en
    `procedencia.md`.
- **Sin dependencias en la consulta:** las figuras se sirven desde el
  propio libro, sin servicios externos (ADR-013).
- **FigureLabs:**
  - nunca se le envían fotografías privadas (FOT-xx), documentos de
    `privado/` ni material de terceros;
  - **antes de versionar** una imagen suya hay que verificar y registrar sus
    condiciones de uso y licencia. Mientras tanto, sus resultados son
    borradores locales.
- **Mecánica:** toda representación mecánica cumple ADR-010 (signos) y
  ADR-012 (sistemas de referencia).
- **Alcance:** la política se aplica a todo el libro: portada, navegación,
  teoría, ejercicios, prácticas, figuras históricas y proyecto del colector.
- **Verificación científica:** toda figura mecánica la revisa el revisor
  científico (ejes, signos, cotas, apoyos). Un render correcto no es una
  validación.

## Reutilización (sin duplicar)

`resistencia@3b2d487` (mismo titular; código MIT, contenido CC BY-SA 4.0)
ya resuelve buena parte del problema. Se adapta registrando la procedencia,
en lugar de reconstruirlo:

- `scripts/compilar_tikz.py`: compila de TikZ a SVG con pdflatex y
  pdftocairo, sella cada SVG con un SHA-256 de sus fuentes (`.tex`, estilo
  común y datos de Julia) y tiene un modo `--comprobar` para la CI, que no
  necesita LaTeX.
- `recursos/tikz/resistencia.sty` (estilo común) y la generación de datos de
  las figuras desde Julia (`scripts/generar_figuras_e01.jl`). En FIM, los
  datos saldrán de `FIM.jl`.
- Las 22 figuras de elasticidad de `recursos/fig/` (cubo de componentes,
  tetraedro de Cauchy, Lamé, Mohr 3D…): candidatas para F01, enlazadas o
  adaptadas con su procedencia.
- `recursos/fig/REGISTRO-FIGURELABS.md`: registro de cada ilustración
  (prompt, trabajo, revisión técnica, uso) con un cupo. Sus imágenes llevan
  marca de agua SynthID y se declaran como generadas con IA.

En FIM: la primera generación de FigureLabs es la roseta de P06 (trabajo
`job_2126718515594235906`, 50 créditos). No se incorpora al libro.

## Alternativas consideradas

- **Solo SVG.** Rigor y modo oscuro, pero renuncia a la tipografía de TikZ y
  a la riqueza ilustrativa de FigureLabs. El profesor la descartó.
- **FigureLabs para todo.** P06 muestra errores geométricos que invalidan su
  uso en figuras con cotas, ángulos o signos.

## Consecuencias

- **Plan Maestro §2:** criterio 13 de aceptación («apoyo visual»). **Plan
  Maestro §5:** se añade TikZ a la tabla de tecnologías.
- **Orden de trabajo:**
  1. sistema visual común: lenguaje gráfico, componentes, cadena TikZ
     reutilizada y registro de FigureLabs;
  2. F01 como referencia visual completa, con figuras reales, legibles,
     interactivas donde ayuden y validadas;
  3. portada y navegación;
  4. F00 y F02–F05;
  5. revisión visual y científica global.
- Todo en PR pequeños, sin interrumpir los hitos científicos de la oleada 1
  ni la distribución de líneas.
- **TikZ:** la CI no necesita TeX. `compilar_tikz.py --comprobar` verifica
  que cada SVG corresponde a sus fuentes.

## Criterios de revisión

- Si FigureLabs mejora su exactitud geométrica, puede revisarse su uso en
  ilustraciones con ángulos.
- Si cambia su licencia, se revisa este ADR.
- Si TikZ resulta necesario en la CI, se evalúa instalar TeX de forma
  reproducible.
