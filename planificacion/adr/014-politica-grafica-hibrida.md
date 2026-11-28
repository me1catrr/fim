# ADR-014 · Política gráfica híbrida: SVG, TikZ, FigureLabs y JS + SVG

- **Estado:** Propuesta (2026-11-28).
  - El profesor decidió la estrategia híbrida.
  - Las reglas de cada familia quedan pendientes de que revise el prototipo
    P06.

## Contexto

El profesor quiere que FIM tenga una identidad visual y didáctica coherente,
desde la portada hasta el último ejercicio, combinando:

- el rigor de un manual universitario de Mecánica;
- la interactividad de un laboratorio computacional;
- la calidad visual de una publicación científica moderna.

El diseño visual forma parte de la enseñanza de la mecánica, no es un adorno
final. Ningún bloque conceptual importante debería ser solo texto y
ecuaciones. Tampoco se trata de llenar las páginas de imágenes.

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

## Decisión

Estrategia **híbrida**. SVG propio es la base técnica, TikZ la herramienta
matemática y FigureLabs el recurso visual y divulgativo. No son alternativas
excluyentes: cada figura usa la tecnología que mejor sirve a su finalidad.

| Familia | Tecnología | Regla |
|:--|:--|:--|
| Esquemas mecánicos: barras, vigas, pórticos, rosetas, apoyos, cargas, cotas | **SVG propio** | Obligatorio cuando la figura fija geometría, signos o condiciones de contorno |
| Diagramas de esfuerzos (N, V, M) y figuras de ejercicios y autoevaluación | **SVG propio** (o TikZ) | Nunca FigureLabs. Se verifican frente a ADR-010 y ADR-012 |
| Diagramas matemáticos: tensores, matrices, deducciones, esquemas tipográficamente densos | **TikZ** | Se versionan el `.tex` y el SVG generado; colores de los tokens; modo oscuro resuelto (fondo propio o adaptación) |
| Simulaciones: el alumnado cambia parámetros, predice y comprueba | **JS + SVG** (o OJS) | Predecir → experimentar → interpretar; alternativa sin JavaScript; ADR-013 |
| Portada, ilustraciones conceptuales, aplicaciones industriales, reconstrucciones históricas, infografías | **FigureLabs** (o SVG) | Revisión técnica obligatoria antes de incorporarla. Nunca como referencia numérica. Se rotula como ilustración |

**Reglas comunes:**

- **Lenguaje gráfico único:**
  - tokens `--fim-*` y trazos, flechas, rótulos y colores semánticos
    comunes (carga, reacción, desplazamiento, esfuerzo);
  - un conjunto pequeño de componentes reutilizables en `_extensions/fim/`
    y `assets/`.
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
- **Verificación científica:** toda figura mecánica la revisa el revisor
  científico (ejes, signos, cotas, apoyos). Un render correcto no es una
  validación.

## Alternativas consideradas

- **Solo SVG.** Rigor y modo oscuro, pero renuncia a la tipografía de TikZ y
  a la riqueza ilustrativa de FigureLabs. El profesor la descartó.
- **FigureLabs para todo.** P06 muestra errores geométricos que invalidan su
  uso en figuras con cotas, ángulos o signos.

## Consecuencias

- **Plan Maestro §2:** criterio 13 de aceptación («apoyo visual»). **Plan
  Maestro §5:** se añade TikZ a la tabla de tecnologías.
- **Primer paso:** sistema visual común (componentes y lenguaje gráfico).
  Después, F01 como referencia visual completa; luego, F00 y F02–F05. Por
  último, una revisión visual y científica global.
- Todo en PR pequeños, sin interrumpir los hitos científicos de la oleada 1
  ni la distribución de líneas.
- **TikZ:**
  - la CI no necesita TeX mientras se versione el SVG generado;
  - un test comprobará que cada `.tex` tiene su SVG.

## Criterios de revisión

- Si FigureLabs mejora su exactitud geométrica, puede revisarse su uso en
  ilustraciones con ángulos.
- Si cambia su licencia, se revisa este ADR.
- Si TikZ resulta necesario en la CI, se evalúa instalar TeX de forma
  reproducible.
