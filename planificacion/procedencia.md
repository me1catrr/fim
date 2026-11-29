# Registro de procedencia y estados de validación

Este registro es obligatorio para cualquier componente, texto, figura, dato o
fragmento de código **no creado desde cero en FIM**: material reutilizado de
otros proyectos del autor, recursos de terceros y contenidos generados con IA
que se incorporen al libro.

## 1. Registro de componentes reutilizados

| ID | Componente en FIM | Origen (repositorio) | Commit de origen | Archivo de origen | Licencia de origen | Acción | Modificaciones | Tests conservados | Fecha | Responsable |
|:--|:--|:--|:--|:--|:--|:--|:--|:--|:--|:--|
| R-01 | `_extensions/fim/bloques.lua` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `scripts/lua/bloques.lua` | MIT | adaptar | Rótulos de FIM (momentos, convenio, verificación, clase de dato ADR-007), sin TikZ ni modo clase, error → salida 1 | Ninguno en origen; cubierto por `tests/test_extension_quarto.py` | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-02 | `_extensions/fim/codigo.lua` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `scripts/lua/codigo.lua` | MIT | copiar | Atributo `data-fim-codigo`; error → salida 1 | Cubierto por `tests/test_extension_quarto.py` y `tests/test_validacion_separada.py` | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-03 | `_extensions/fim/ejercicios.lua` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `scripts/lua/ejercicios.lua` | MIT | adaptar | Ruta `assets/js/`, bloques de diagnóstico, validación estricta del contrato | DOM tests (R-08) y `tests/test_extension_quarto.py` | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-04 | `_extensions/fim/num.lua` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `scripts/lua/num.lua` | MIT | adaptar | Carpeta `fim-referencia` (por defecto `data/referencia/`), marca `data-fim-num` | `tests/test_extension_quarto.py` | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-05 | `_extensions/fim/pregunta.lua` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `scripts/lua/pregunta.lua` | MIT | adaptar | Carpeta configurable, `diagnosticos`, claves estrictas | `tests/test_extension_quarto.py` | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-06 | `_extensions/fim/estado_capitulo.lua` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `scripts/lua/version_tema.lua` | MIT | adaptar | Dos estados independientes (científico/editorial y comprobación informática) | `tests/test_extension_quarto.py`, `tests/test_validacion_separada.py` | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-07 | `assets/js/ejercicios-core.js`, `assets/js/ejercicios.js` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `recursos/js/ejercicios-core.js, recursos/js/ejercicios.js` | MIT | adaptar | Notación científica con coma, unidades SI, diagnóstico, Enter, región viva, clave `fim.ej.v1.` | Sí (R-08) + `assets/js/ejercicios-fim.test.js` (nuevo) | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-08 | `assets/js/ejercicios-core.test.js`, `assets/js/ejercicios.dom.test.js`, `assets/js/test/dom-falso.js` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `recursos/js/ejercicios-core.test.js, recursos/js/ejercicios.dom.test.js, recursos/js/test/dom-falso.js` | MIT | copiar | Prefijo de almacenamiento; DOM falso con teclas y diagnósticos | Son los tests | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-09 | `assets/js/contraste.test.js` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `recursos/js/contraste.test.js` | MIT | adaptar | Lee los tokens `--fim-*` de `fim-claro.scss` y `fim-oscuro.scss` | Es un test | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-10 | Estilos de componentes en `assets/css/fim.css` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `recursos/css/resistencia.css` | MIT | adaptar | Tokens `--fim-*`, solo bloques, ejercicios y estado | `contraste.test.js` | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-11 | `LICENSE` (texto MIT) | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `LICENSE` | MIT | copiar | Ninguna (mismo titular) | — | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-12 | Modelo de `LICENSE-CONTENIDO` y `CITATION.cff` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `LICENSE-CONTENIDO, CITATION.cff` | MIT | adaptar | Textos de FIM; exclusión de las fotos FOT-xx | — | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-13 | Patrón servidor + DevTools de `scripts/revisar_componentes.mjs` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `scripts/lib/navegador.mjs` | MIT | referencia | Código nuevo; solo se toma la idea | — | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-14 | Ideas de `::: retro` y parser con coma decimal | resonancia (github.com/me1catrr/resonancia) | `4491572` | `recursos/js/ejercicios.js` | MIT | referencia | Reimplementado en `ejercicios-core.js` | — | 2026-11-28 | R. Castro Triguero (asistido por IA) |
| R-15 | Escritor JSON de `code/julia/FIM.jl/src/referencia.jl` (`escribir_referencia`) | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `scripts/generar_referencia_e01.jl` | MIT | adaptar | Escape JSON correcto (el original usaba `repr`), `nothing` → `null`, claves ordenadas, `NamedTuple` como objeto, bloque de metadatos, escritura atómica, lector y comparación tolerante | `code/julia/FIM.jl/test/test_referencia.jl` (nuevo) | 2026-11-28 | Línea Núcleo (asistida por IA); registrado por la coordinadora |
| R-16 | Tensiones, deformaciones y constitutivas de `code/julia/FIM.jl/src/tensiones.jl` (propuesta de F01, `code/julia/propuestas/f01/`, commit `50cbdfe`, integrada en N1b) | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `Resistencia.jl/src/Tensiones.jl` | MIT | adaptar | MPa·mm → SI; nombres ASCII de ADR-011 (`traccion` → `vector_tension`, `rotar` → `rotar_tensor`, claves `sigma_n`, `tau`); tolerancia de `es_simetrica` relativa sin suelo; supresión de funciones no usadas; funciones nuevas de deformaciones y constitutivas | `code/julia/FIM.jl/test/test_tensiones.jl`, `test_tensiones_signos.jl` | 2026-11-28 | Líneas F01 y Núcleo (asistidas por IA); registrado por la coordinadora |
| R-17 | Álgebra 3×3, Jacobi y Mohr de `assets/js/tensiones.js` (interactivo P01 de F01) | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `recursos/js/tensiones.js` | MIT | adaptar | SI; nombres alineados con `FIM.jl`; funciones nuevas de deformaciones y constitutivas; supresión de lo que F01 no usa | `assets/js/tensiones.test.js` (contraste con `data/referencia/f01.json`) | 2026-11-28 | Línea F01 (asistida por IA); registrado por la coordinadora |
| R-18 | `scripts/compilar_tikz.py` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `scripts/compilar_tikz.py` | MIT | adaptar | Rutas de FIM; tematización (colores → `var(--fim-fig-*)`, ids con prefijo, sin tamaño fijo, sin fondo opaco); reglas de legibilidad (12 pt, nada por debajo de `\normalsize`, ancho ≤ 277 pt); `\fimdato` genérico sobre `data/referencia/*.json` | `tests/test_figuras.py` (adaptado de `pruebas/herramientas/test_compilar_tikz.py` y ampliado) | 2026-11-28 | Línea Visual (asistida por IA); registrado por la coordinadora |
| R-19 | `assets/figures/tikz/fim.sty` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `recursos/tikz/resistencia.sty` | MIT | adaptar | Paleta igual al tema claro `--fim-fig-*`; estilos semánticos de FIM; `\fimdato`; sin pgfplots | `tests/test_figuras.py` | 2026-11-28 | Línea Visual (asistida por IA); registrado por la coordinadora |
| R-20 | `assets/figures/REGISTRO-FIGURELABS.md` | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `recursos/fig/REGISTRO-FIGURELABS.md` | CC BY-SA 4.0 | adaptar | Columnas de licencia, datos enviados y revisión; reglas de ADR-014; entrada de P06 | — | 2026-11-28 | Línea Visual (asistida por IA); registrado por la coordinadora |
| R-21 | Geometría de la galga en `_extensions/fim/figuras/simbolos.svg` | FIM, prototipo P06 (PR #13) | `7681994` | `pruebas/p06/roseta-svg.html` | MIT (propio) | adaptar | Escala común, tokens `--fim-fig-*`, color heredado | `tests/test_figuras.py` | 2026-11-28 | Línea Visual (asistida por IA); registrado por la coordinadora |
| R-22 | Figura TikZ `assets/figures/tikz/f01-cubo-tensiones.tex` (F01, cubo de componentes de tensión) | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `recursos/tikz/cubo-componentes.tex` | Código MIT; figura CC BY-SA 4.0 (mismo titular) | adaptar | Ejes x →, y ↑, z ⊙ (antes x ⊙, y →, z ↑); notación y estilos de `fim.sty`; tokens del tema | `scripts/compilar_tikz.py --comprobar` | 2026-11-28 | Línea F01 (asistida por IA); registrado por la coordinadora |
| R-23 | Figura TikZ `assets/figures/tikz/f01-tetraedro-cauchy.tex` (F01, tetraedro de Cauchy) | resistencia (github.com/me1catrr/resistencia) | `3b2d487` | `recursos/tikz/tetraedro-cauchy.tex` | Código MIT; figura CC BY-SA 4.0 (mismo titular) | adaptar | Ejes y notación de FIM; estilos de `fim.sty`; tokens del tema | `scripts/compilar_tikz.py --comprobar` | 2026-11-28 | Línea F01 (asistida por IA); registrado por la coordinadora |
| R-24 | Datos de contraste externo `data/externos/calfem/b07.json` y `b24.json` (B-07 y B-24) | CALFEM, calfem-python (github.com/CALFEM/calfem-python) | `dc7d250` (etiqueta v3.6.16) | Funciones `bar2e`, `bar2s`, `beam2e`, `beam2s`, `assem`, `solveq`, `extract_ed` (ejecutadas, no copiadas) | MIT | ejecutar y guardar resultados | Solo se versionan las salidas numéricas con su procedencia (generador `scripts/referencias_externas/calfem_b07_b24.py`, Python 3.11, sesión aislada); CALFEM no es dependencia de FIM (ADR-001) | Contraste en `code/julia/FIM.jl/test/` (N2d, PR #34, pendiente de fusión) | 2026-11-28 | Sesión aislada CALFEM (asistida por IA); registrado por la coordinadora |
| R-25 | Datos de los ejemplos resueltos de F04 (celosía y pórtico) | CALFEM, calfem-python (github.com/CALFEM/calfem-python) | `dc7d250` (etiqueta v3.6.16) | `examples/exs_bar2.py`, `examples/exs_beam2.py` | MIT | adaptar (datos, no código) | Geometría, cargas y propiedades reescritas en Julia (`generar_f04.jl`) con nombres de ADR-011, SI y convenios ADR-010/012; sin copia de código | `comprobar_referencias.jl` y contraste con B-07 | 2026-11-28 | Línea F04 (asistida por IA, PR #35); registrado por la coordinadora |

Todos los componentes copiados o adaptados conservan en su cabecera el aviso
MIT y la referencia a este registro. Los repositorios de origen no se han
modificado: `resistencia` sigue en `3b2d487` y `resonancia` en `4491572`, sin
cambios locales (comprobado el 2026-11-28).

Reglas:

- **Acción:** `copiar` (cambios mínimos), `adaptar` (cambios relevantes) o
  `referencia` (solo inspiración, sin copia).
- Copiar requiere commit exacto (`git rev-parse HEAD` del origen) y conservar
  los avisos de licencia que exija el origen.
- Los tests asociados se copian junto con el componente y se registran.
- No se modifican los repositorios de origen.

## 2. Recursos de terceros (texto, figuras, datos, software)

| ID | Recurso | Autor / organismo | URL o DOI | Licencia | Uso en FIM | Atribución exigida | Estado de verificación |
|:--|:--|:--|:--|:--|:--|:--|:--|
| RT-01 | Dimensiones nominales h, b, t_w, t_f y r de seis perfiles IPE (D-09) | ArcelorMittal Commercial Sections S.A., «Sales Programme — Sections and Merchant Bars», edición 2026-V3 | https://sections.arcelormittal.com/repo/Sections/Sections_MB_ArcelorMittal_FR_EN_DE_V2026-3.pdf | Sin licencia abierta; los términos de uso (https://sections.arcelormittal.com/Terms_of_use_and_credits/EN) no permiten copiar ni distribuir | Solo cinco dimensiones nominales por perfil, citadas como dato técnico en `code/julia/referencia/generar_d09.jl` y `data/referencia/d09.json`; ni el PDF ni sus tablas de propiedades se versionan ni se publican | Cita de la fuente y la edición en el JSON y en el libro | Verificado en el PDF el 2026-11-28 (Núcleo); contraste local de propiedades sin publicar (`fuentes-historia-datos.md`, D-09) |

Reglas:

- Las licencias de FIM (MIT para código, CC BY-SA 4.0 para contenido
  original; confirmadas el 2026-11-28) **no se aplican** a recursos de
  terceros, que conservan la suya.
- Código, texto, figuras y datos se revisan por separado.
- Ningún material de `privado/` (guías docentes, material del Bloque II de FIM, Máquinas) se
  reproduce en el repositorio; solo se resume o se enlaza a la fuente pública.

## 3. Estados de validación

Todo material docente (página, ejemplo, figura, interactivo, código, dato)
lleva un estado en sus metadatos o en este registro:

| Estado | Significado | Quién |
|:--|:--|:--|
| `borrador-ia` | Generado o asistido por IA; no revisado | Asistente |
| `revision-cientifica` | Hipótesis, formulación, unidades y signos comprobados | Revisor científico |
| `revision-computacional` | Código con tests verdes y contraste independiente | Revisor computacional |
| `revision-tecnologica` | Accesibilidad, navegador, rendimiento, mantenimiento | Revisor técnico |
| `aprobado-docente` | Aprobado por el profesor para su uso en clase | **Profesor responsable** |

Las cuatro revisiones son independientes. Ninguna revisión automática ni de un
asistente equivale a `aprobado-docente`.

## 4. Contenidos generados con IA

Todo contenido generado con IA es un borrador pendiente de revisión del
profesorado. Al incorporarlo se registra: herramienta, fecha, tarea
encomendada y revisión humana realizada.
