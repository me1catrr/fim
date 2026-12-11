# Extensión `fim` (Quarto)

Componentes comunes del libro FIM · Bloque III. Se registra en `_quarto.yml`
con `filters: [fim]`; los shortcodes se cargan solos. Procedencia de cada
pieza: `planificacion/procedencia.md` (R-01…R-14).

**Regla general:** cualquier contrato mal formado **hace fallar el render**
(salida con código 1). No se publica nada roto. Lo comprueba
`tests/test_extension_quarto.py`.

## Cajas didácticas (`bloques.lua`)

**Uso:** `::: {.clase titulo="…"} … :::`. El rótulo es texto y el icono lo
pone el CSS, así que el color nunca es la única señal.

| Clase | Rótulo |
|:--|:--|
| `antes`, `durante`, `despues` | Momentos del capítulo (Plan Maestro §2) |
| `definicion`, `teorema`, `ejemplo`, `idea-clave` | Contenido |
| `hipotesis`, `convenio`, `verificacion` | Hipótesis y validez · Convenio de signos (ADR-010) · Verificación |
| `advertencia`, `errores` | Avisos |
| **Culturales**: `historia`, `idea-calculo`, `mundo-real`, `sabias`, `fallo` | Historia de la ingeniería · La idea que cambió el cálculo · Ingeniería en el mundo real · ¿Sabías que…? · Cuando la ingeniería falla. **Obligatorio** `::: fuentes` dentro: sin él, el render falla. Opcional `::: reflexion` |
| `clase-dato` con `clase="DOC-LA|DOC-OP|NOR|MED|NUM|IDE|SIN|HIP"` | Clase de dato (ADR-007). Un código desconocido hace fallar el render |
| `profundizar`, `resolucion`, `codigo` | Bloques plegables (`<details>`) |

**Directriz editorial** (2026-11-28):

- una o dos fichas culturales por capítulo, sin minutos añadidos;
- fuentes registradas en `planificacion/fuentes-historia-datos.md`;
- imágenes con atribución y licencia en `planificacion/procedencia.md`.

## Código desde fichero probado (`codigo.lua`)

```
{{< codigo archivo="code/julia/…/archivo.jl" region="nombre" lang="julia" >}}
```

- **Origen:** solo líneas entre `#region nombre` y `#endregion` de un fichero
  **ejecutable y probado**.
- **Obligatorio:** el fichero debe estar citado en algún test (lo exige
  `tests/test_validacion_separada.py`).
- **Errores:** si falta el fichero o la región, el render falla.

## Cifras desde JSON (`num.lua`)

```
{{< num archivo ruta.con.puntos dec=2 unidad=kN·m >}}
```

- **Origen:** lee `data/referencia/<archivo>.json`, generado en Julia
  (ADR-002). Otra carpeta se indica con el metadato `fim-referencia`.
- **Formato:** coma decimal y espacio no separable antes de la unidad.
- **Errores:** si falta la clave, el render falla.

## Ejercicios autocorregibles (`ejercicios.lua` + `assets/js/ejercicios*.js`)

```
::: {#id-estable .ejercicio tipo="numerico" nivel="2" intentos="3"
     respuesta="12.5" tolrel="0.01" unidad="kN"}
Enunciado.

::: {.diagnostico caso="signo"}
Explicación específica de ese error.
:::
::: pista
…
:::
::: solucion
Solución explicada.
:::
:::
```

**Tipos:** `opcion` (única o múltiple), `vf` (con `razonado="si"`),
`numerico`, `error`, `prediccion`, `grafica`, `reflexion`, `oral` y
`problema`.

**Atributos:**

| Atributo | Contenido |
|:--|:--|
| `id` | Obligatorio y estable: el progreso se guarda en el navegador con la clave `fim.ej.v1.<id>` |
| `respuesta` | Numérica, obligatoria en los ejercicios numéricos |
| `tol` / `tolrel` | Tolerancia absoluta y relativa, no negativas. Vale la mayor; si no se dan, 1 % relativo |
| `unidad` | De la tabla cerrada: N, kN, m, mm, Pa, MPa, GPa, N·m, kN·m, rad, ° |
| `intentos` | Número máximo de intentos |
| `nivel` | 1–4 |
| `duracion` | Minutos (0–15): insignia «≈ N min» |
| `fuente` | `"archivo ruta.con.puntos"`: el valor esperado sale del JSON de referencia (ADR-002). **Obligatorio en los numéricos de `chapters/`** |
| `desbloquea` | Solo en `prediccion`: id (sin `#`) del interactivo que permanece bloqueado (`inert` y aviso textual) hasta fijar la predicción |

**Cómo se lee la respuesta del alumnado:**

- **Números:** coma o punto decimal, signo menos tipográfico, `3,07·10^-2`,
  `3,07×10⁻²`, `3,07e-2`.
- **Unidades:** con unidad se convierte a la esperada (`12 500 N` vale como
  `12,5 kN`); sin unidad se toma la esperada.
- **Entradas no válidas no gastan intento:** vacía, no numérica, unidad
  desconocida o de otra magnitud.

**Diagnóstico de errores esperados** (solo en ejercicios numéricos; se
muestra el primero que coincide, con la misma tolerancia):

| Caso | Se activa cuando la respuesta… |
|:--|:--|
| `signo` | es −(esperado): convenio u orientación |
| `unidades` | es esperado·10^(±3k): mm/m, kN/N, MPa/Pa… |
| `factor` con `factor="2"` | es esperado·factor |
| `valor` con `fuente="archivo ruta"` o `valor="…"` | coincide con un resultado erróneo concreto (ejes local y global intercambiados…). **En `chapters/` es obligatorio `fuente=`**: el valor erróneo esperado también sale del JSON de Julia (ADR-002); `valor=` solo se admite fuera de los capítulos |
| `otro` | no coincide con ninguno de los anteriores |

**Reglas de microevaluación en `chapters/`**, comprobadas en el render
(directriz del 2026-11-28):

- intentos ilimitados: el atributo `intentos` está prohibido;
- toda actividad lleva `::: solucion` explicada;
- cada opción lleva su retroalimentación;
- cada numérico lleva al menos una pista o un diagnóstico y usa `fuente`;
- no se muestran puntuaciones ni recuento de intentos.

La cobertura por subsección la comprueba
`scripts/comprobar_microevaluacion.py`; una excepción se declara con
`{.agrupada motivo="…"}`.

**Solución y razonamiento:** `::: solucion` y `::: razonamiento` se
despliegan tras el primer intento. Sin JavaScript todo queda visible.

## Banco de preguntas (`pregunta.lua`)

**Uso:** `{{< pregunta id >}}` o `{{< pregunta todas [nivel=2] [clase=true] >}}`.
La página declara `preguntas: archivo.yml`.

**Claves permitidas** (cualquier otra hace fallar el render):

- `id`, `tipo`, `nivel`, `clase`, `intentos`;
- `enunciado`;
- `opciones: [{texto, correcta, feedback}]`;
- `respuesta` o `fuente: "archivo ruta"`, que toma el número del JSON de
  referencia;
- `tol`, `tolrel`, `unidad`, `razonado`, `multiple`;
- `pistas`, `solucion`, `razonamiento`;
- `diagnosticos: [{caso, factor, valor | fuente, texto}]`;
- `duracion`, `desbloquea`.

## Estado del capítulo (`estado_capitulo.lua`)

**Uso:** página con `capitulo-id: F04`, y entrada en `_versiones.yml`:

```yaml
versiones:
  F04: { version: "0.1", estado: borrador-ia, revision: "…" }
```

**Dos estados independientes:**

1. **Científico y editorial:** `borrador-ia` → `revision-cientifica` →
   `revision-computacional` → `revision-tecnologica` → `aprobado-docente`.
   Lo asigna siempre una persona; ningún script lo eleva (lo comprueba un
   test).
2. **Comprobación informática:** render, pruebas, datos, accesibilidad y
   navegador. Sale de `_estado-informatico.json`, que genera CI con
   `scripts/estado_informatico.py`. La etiqueta visible nunca dice
   «validado».

## Estado de un capítulo en la portada (`estado.lua`)

**Uso:** `{{< estado F01 >}}`.

- **Etiqueta:** muestra el estado científico y editorial y la versión,
  leídos de `_versiones.yml`, que asigna el profesor; nunca se teclean.
- **Enlace:** añade «Abrir F01 →» solo si existe `chapters/f01-*/index.qmd`
  **y** está en `book.chapters`, como ruta o como entrada `href:` (con su
  rótulo `text:`), de modo que el enlace funcione en el libro
  publicado.
- **Sin entrada en `_versiones.yml`:** muestra «En preparación», con borde
  discontinuo.
- **Errores:** un estado desconocido o un identificador fuera de F00–F05
  hacen fallar el render. Los estados válidos son los de
  `estado_capitulo.lua`; lo comprueba `tests/test_portada.py`.

## Dedicaciones desde el temario (`temario.lua`)

**Uso:** las horas se leen de `temario.toml`, la fuente única que valida
`scripts/comprobar_temario.py`, y nunca se teclean.

- `{{< temario F01 antes >}}` y `{{< temario F01 despues >}}`: «30 min» y
  «3 h 30 min».
- `{{< temario F01 sesion >}}`: «4 h», con el descanso incluido.
- `{{< temario F00 autonomo >}}`: la preparación autónoma de F00.
- `{{< temario F01 dedicacion >}}`: «30 min antes · 4 h presenciales ·
  3 h 30 min después». En F00 da «3 h de preparación autónoma».
- `{{< temario total antes|despues|presencial|autonomo|sesiones >}}`: los
  totales del bloque.
- `{{< temario grafico >}}`: figura SVG accesible con el reparto de las
  horas (presencial, F00, antes y después).
  - Cada parte lleva un número, que enlaza la barra con la leyenda sin
    depender del color.
  - Va dentro de `::: {#fig-…}` con su pie.

**Errores:** una unidad o un campo desconocidos hacen fallar el render, y
también un total autónomo distinto de `horas_autonomas`.
`tests/test_portada.py` contrasta las cifras con `tomllib`.

## Fotografías locales (`foto.lua`)

**Uso:** `{{< foto FOT-03 >}}`, con el catálogo público en `data/fotos.yml`.

- **Por defecto**, alternativa textual: descripción y pie de la central.
- **La imagen solo aparece** si el render es local con
  `FIM_FOTOS_LOCALES=1` y existe el derivado en `assets/fotos-privadas/`
  (carpeta ignorada).
- **Derivados:** los genera `python3 scripts/derivar_fotos.py` (solo JPEG,
  macOS/`sips`). Respeta la orientación EXIF, elimina APP1–APP15 y COM y
  valida el resultado.
- **Comprobación:** `scripts/check_site.py` rechaza originales, derivados en
  un render no local y cualquier JPEG con metadatos.

## Figuras (`figura.lua`, `tikz.lua`, `figuras/simbolos.svg`)

Política gráfica de ADR-014: **SVG propio** para la geometría mecánica,
**TikZ** para los diagramas matemáticos y **FigureLabs** solo para
ilustraciones (registro en `assets/figures/REGISTRO-FIGURELABS.md`; de
momento ninguna se incorpora). Toda figura mecánica cumple ADR-010 y ADR-012
y la revisa el revisor científico.

### Lenguaje gráfico: tokens `--fim-fig-*`

Definidos en `fim-claro.scss` y `fim-oscuro.scss`. Contraste ≥ 4,5:1 sobre
`fim-fig-fondo`, `fim-fig-relleno`, `fim-surface` y `fim-card` en los dos
temas (lo comprueba `assets/js/contraste.test.js`).

El color nunca es la única señal: cada familia tiene además su trazo, su
punta y **siempre un rótulo** (P, q, R_A, δ, N, V, M, L…).

| Familia | Token y clase | Trazo y punta | Uso |
|:--|:--|:--|:--|
| Carga | `carga` | Continuo grueso, punta rellena | Acciones aplicadas: P, q, M |
| Reacción | `reaccion` | Continuo grueso, **punta hueca** | Reacciones de apoyo |
| Desplazamiento | `desplazamiento` / `deformada` | **Discontinuo**, punta abierta (chevrón) | δ, giros, deformada exagerada |
| Esfuerzo | `esfuerzo` / `diagrama` | Continuo; área translúcida en diagramas | N, V, M (ADR-010) |
| Apoyo | `apoyo` | Continuo con rayado | Empotramientos, articulaciones, deslizaderas |
| Cota | `cota` | Fino, flechas en los dos extremos, líneas guía | Longitudes y ángulos |
| Eje | `eje` | Medio, punta rellena, rótulo en cursiva | Sistemas de ADR-010 y ADR-012 |
| Pieza, texto, notas | `trazo`, `texto`, `tenue`; cuerpo con `relleno` | — | Barras, chapas, secciones, rótulos |

### Escala tipográfica (legible a 375 px)

- **Ancho del viewBox ≤ 400** unidades; sin `width` ni `height`: la figura
  ocupa la columna (máximo 28 rem en escritorio; `fim-fig-ancha` la deja
  ocupar la columna completa).
- **Rótulos de 18 unidades** (texto, notas y subíndices) y **magnitudes de
  21** (`fim-fig-mat`, cursiva matemática). A 375 px la columna mide 324 px:
  18 unidades son 14,6 px, por encima del texto secundario del libro
  (0,82 rem = 13,9 px). `revisar_componentes.mjs` lo mide en Chrome.
- Rótulo sobre líneas: `fim-fig-halo` (borde del color de fondo).

### SVG en línea

````
::: {#fig-voladizo}
```{=html}
<svg class="fim-fig" id="voladizo" viewBox="0 0 400 242" data-niveles="conceptual">
  <title>Título breve</title>
  <desc>Descripción textual completa: geometría, cargas, apoyos, ejes y signos.</desc>
  <rect class="fim-fig-cuerpo" x="70" y="103" width="260" height="14"/>
  <use href="#fim-s-empotramiento" class="fim-fig-apoyo" transform="translate(70,110)"/>
  <use href="#fim-s-carga-puntual" class="fim-fig-carga" transform="translate(330,103)"/>
  <g class="fim-fig-tecnica">…ejes, cotas, nomenclatura…</g>
  <g class="fim-fig-solo-conceptual">…rótulos en palabras…</g>
</svg>
```

Pie de la figura (Quarto la numera: @fig-voladizo).
:::
````

**Contrato** (`figura.lua`; si no se cumple, el render falla):

- `class="fim-fig"`, un `<svg>` por bloque;
- `<title>` y `<desc>` no vacíos: el filtro añade `role="img"`, ids y
  `aria-labelledby`;
- `viewBox` con ancho ≤ 400 y sin `width`/`height`;
- **sin colores escritos a mano** (`#…`, `rgb()`, `hsl()`): solo clases
  `fim-fig-*` o `var(--fim-fig-…)`;
- `data-niveles="conceptual|tecnica"` exige elementos `.fim-fig-tecnica`.

**Dos niveles de detalle** (`data-niveles`, `assets/js/figuras.js`):

- `.fim-fig-tecnica`: ejes, cotas, nomenclatura, signos y parámetros;
- `.fim-fig-solo-conceptual`: rótulos en palabras de la vista conceptual;
- **sin JavaScript** se ve la vista técnica completa;
- con JavaScript, un grupo de dos botones (`aria-pressed`, región viva)
  alterna las vistas; el valor de `data-niveles` es la vista inicial;
- al imprimir se ve siempre la técnica.

### Datos de referencia e interactivos (ADR-002)

Las cifras de una figura salen de `data/referencia/*.json` (o de la carpeta
del metadato `fim-referencia`), nunca escritas a mano:

- `data-fim-datos="f01 e01[; f01 material]"` en el `<svg>`: el filtro vuelca
  en `data-fim-valores` (JSON) los **números** de esos subárboles, con claves
  `e01.eps_a_me` (listas desde 1). Lo lee el módulo interactivo.
- Las cifras visibles se escriben con `{{< num f01 e01.eps_a_me dec=0 >}}`
  **dentro del propio SVG** (Quarto expande los shortcodes en el HTML en
  bruto). Así, **sin JavaScript**, la figura ya muestra los valores de
  referencia.
- `data-fim-interactivo="nombre"` carga `assets/js/nombre.js` (si no existe,
  el render falla). El módulo trabaja sobre el SVG estático y añade sus
  controles; sus cálculos van en un núcleo puro con tests contra el JSON.
- Si falta el JSON o la ruta, el render falla (y `num` falla si falta el número).

**Roseta de E01** (`data-fim-interactivo="roseta"`, `assets/js/roseta.js` y
`roseta-core.js`; demostración en `pruebas/roseta-e01.qmd`):

- **Partes del SVG** que mueve el módulo: `data-roseta="giro"`, que es el
  grupo de las galgas; `etiqueta-a|b|c`, `etiqueta-45`, `arco-psi`,
  `etiqueta-psi`, `principal`, `lectura-a|b|c`, `psi` y `suma`.
- **Atributos del `<svg>`:** el centro `data-roseta-cx` y `data-roseta-cy`,
  y el radio de los rótulos, `data-roseta-r-etiqueta`.
- **Controles:**
  - giro ψ ∈ [−90°, 90°] con deslizador y teclado, y botón «Volver a ψ = 0°»;
  - casilla de la dirección principal;
  - curva ε(θ) con las tres lecturas;
  - región viva con las lecturas y εa + εc.
- **Secuencia:** predecir (`tipo="prediccion"` con `desbloquea`), experimentar
  e interpretar (θp con `fuente="f01 e01.theta_p_deg"`).
- **Uso en un capítulo** (una vez por página; el SVG vive en
  `assets/figures/roseta/_roseta-e01.qmd`, de la línea Visual):

  ```
  ::: {#fig-e01-roseta-interactiva}
  {{< include ../../assets/figures/roseta/_roseta-e01.qmd >}}

  Pie de la figura.
  :::
  ```

### Biblioteca de símbolos (`figuras/simbolos.svg`)

Se inserta una vez en cada página que la usa. Cada símbolo se dibuja
alrededor de su punto de inserción (0,0) y toma el color de la clase del
`<use>`: `<use href="#fim-s-…" class="fim-fig-…" transform="translate(x,y) rotate(a)"/>`.

| Símbolo | Punto (0,0) y orientación |
|:--|:--|
| `fim-s-empotramiento` | Muro vertical; la pieza llega desde +x |
| `fim-s-articulacion`, `fim-s-deslizante` | Rótula en (0,0), apoyo hacia +y (abajo) |
| `fim-s-carga-puntual` | Punta en (0,0), llega desde arriba |
| `fim-s-reaccion` | Punta hueca en (0,0), llega desde abajo |
| `fim-s-momento` | Antihorario = positivo alrededor de +x (ADR-012); horario con `scale(-1,1)` |
| `fim-s-hacia-lector` (⊙), `fim-s-hacia-dentro` (⊗) | Centro en (0,0) |
| `fim-s-ejes-seccion` | Global físico en la sección: y ↑, z ←, x ⊙ (ADR-010/012) |
| `fim-s-ejes-2d` | Computacional 2D: X₂D = −z →, Y₂D = y ↑, φ antihorario (ADR-012) |
| `fim-s-ejes-locales` | x̄ →, ȳ ↑ sin rótulos (giran con la barra; se rotulan aparte) |
| `fim-s-galga` | Centrada, alineada con +x |

| `fim-s-signo-mas` (⊕), `fim-s-signo-menos` (⊖) | Centro en (0,0); signo de una zona de un diagrama |
| `fim-s-angulo-recto` | Vértice en (0,0), entre la derecha y arriba; `rotate(a)` |

**Diagramas de esfuerzos N, V, M** (ADR-010 y ADR-012):

- área con `class="fim-fig-diagrama fim-fig-rayado"`: rayado perpendicular
  al eje de la barra (patrón `fim-p-rayado-esfuerzo`). En una barra
  inclinada se dibuja dentro de un `<g transform="rotate(…)">`, para que el
  rayado gire con ella;
- signo de cada zona con ⊕/⊖, no solo con color, y valores rotulados;
- M se dibuja del lado de la fibra traccionada.

**Cota angular:** arco centrado en el vértice con `class="fim-fig-cota"`,
`marker-start` y `marker-end` = `url(#fim-m-cota)` y el ángulo rotulado.

**Trazos de longitud libre:**

- puntas `marker-end="url(#fim-m-FAMILIA)"`, con `FAMILIA` = `carga`,
  `reaccion`, `esfuerzo`, `desplazamiento`, `eje`, `cota` o `trazo`;
- cotas con `marker-start` y `marker-end` a la vez;
- carga distribuida: rectángulo con `fill="url(#fim-p-carga-distribuida)"`,
  de 44 de alto y ancho múltiplo de 20.

### TikZ → SVG tematizado (`scripts/compilar_tikz.py`, `tikz.lua`)

```
{{< tikz nombre titulo="…" desc="…" >}}
```

- **Fuentes:** `assets/figures/tikz/nombre.tex`, con
  `\documentclass[12pt,border=2pt]{standalone}` y `\usepackage{fim}`.
- **Colores y estilos:** solo los colores `fim…` de `fim.sty` (mismos
  valores que el tema claro) y sus estilos `carga`, `reaccion`, `esfuerzo`,
  `desplazamiento`, `apoyo`, `cota`, `eje`, `cuerpo`, `guia`.
  - Para aclarar, `opacity`; nunca mezclas como `fimcarga!30`.
  - Sin tamaños menores que `\normalsize`.
  - Ancho natural ≤ 277 pt.
- **Datos:** los números salen de `data/referencia/*.json` con
  `\fimdato{f01.e01.clave}` (ADR-002).
- **Compilación:** `python3 scripts/compilar_tikz.py`, con pdflatex y
  pdftocairo.
  - Fondo transparente.
  - Cada color pasa a `var(--fim-fig-…, #claro)`, con ids `fimtk-nombre-…` y
    sin tamaño fijo.
  - Un sello SHA-256 queda en `sellos.json`. Cubre el `.tex`, `fim.sty`, las
    tablas `datos/*.dat` y **solo los valores citados con `\fimdato`**, no el
    JSON entero: regenerar el JSON sin cambiar esos números (por ejemplo, sus
    `metadatos.huellas`) no desfasa la figura.
- **En la página:** el shortcode inserta el SVG **en línea**, para que siga
  el tema claro u oscuro (una `<img>` no vería el CSS del libro). Ancho
  máximo de 1,8 px por punto; cada figura TikZ, una vez por página.
- **Curvas de resultados:** pgfplots con la paleta, en ejes, rejilla,
  leyenda y series. Cada serie se distingue también por el trazo: continuo,
  discontinuo, punto y raya o puntos. Los datos salen de `\fimdato` o de
  `datos/*.dat` generados con FIM.jl.
- **CI sin LaTeX:** `python3 scripts/compilar_tikz.py --comprobar` comprueba
  sellos, contrato de las fuentes y SVG (`tests/test_figuras.py`).

### Cobertura gráfica (`scripts/comprobar_figuras.py`)

**Directiva del profesor** (2026-11-28, «máxima densidad gráfica»): cada
sección y subsección, de teoría y de prácticas, lleva figuras o gráficos
explicativos con función didáctica.

**Qué hace el script:**

- Lista los `###` (y los `##` sin subsecciones) de `chapters/**` que no
  tienen ninguna figura, interactivo ni diagrama.
- Cuenta como figura: `::: {#fig-…}`, una imagen, `<svg class="fim-fig">`,
  `{{< tikz >}}`, `{{< foto >}}`, un include de `assets/figures/` o un bloque
  `{ojs}`, `{mermaid}` o `{dot}`.
- Quedan fuera los objetivos, las referencias y el guion de la sesión.
- Resuelve los `{{< include … >}}` relativos al fichero que los incluye, de
  forma recursiva (por ejemplo, `figuras/_fig-*.qmd`). Un ciclo o un include
  inexistente se avisan; dentro de un bloque de código no se resuelven.

**Excepciones:** se declaran en el título, con
`### Título {.sin-figura motivo="…"}`.

**Modos:**

- **Informe** (por defecto): no falla.
- **`--estricto`**: falla si algo falta. Se activará cuando lo decida el
  profesor.


## Modo aula, hoja de ruta y «Sé hacer…» (`aula.lua` + `assets/js/aula.js`)

`aula.lua` carga `assets/js/aula.js` en todas las páginas HTML.

- **Modo aula** (botón junto a la barra lateral; en móvil, en la barra
  superior): oculta navegación, índice y pie, amplía texto, ecuaciones,
  figuras (hasta el 68 % de la altura) y código, y recorre la página por
  títulos, figuras, ecuaciones, actividades, bloques, tablas y código con → / ←
  o PageDown / PageUp (mando de presentaciones). Esc sale. Los atajos no
  actúan con el foco en un control (campo, botón, desplegable, deslizador,
  ejercicio o interactivo) ni con teclas modificadoras. Se conserva al cambiar
  de página (`sessionStorage`, clave `fim.aula.v1`).
- **Hoja de ruta** (`.fim-hoja-ruta`, `.fim-momento-{antes,durante,despues,profundizar}`,
  `details.fim-bloque`): el contenedor `[data-fim-plegado]` (con `hidden`)
  recibe los botones «Abrir todas / Cerrar todas».
- **«Sé hacer…»** (`[data-fim-competencias="F0N"]` con
  `input[data-fim-comp="id"]`): marcas personales en `localStorage`, clave
  `fim.comp.v1.F0N.id`. No se envían a ningún sitio ni cuentan para la nota.

Sin JavaScript, los bloques se pliegan solos y las casillas funcionan sin
guardarse.
