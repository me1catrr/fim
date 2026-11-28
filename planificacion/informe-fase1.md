# Informe de la Fase 1 · Infraestructura Quarto y plantilla de capítulo

Fecha: 2026-11-28 · Estado: **implementada y verificada; pendiente de
revisión del profesor**. No se ha hecho commit, push ni ningún despliegue.

## 1. Alcance ejecutado

Plan aprobado (v2) con los seis ajustes del profesor:

- **A.** Ejercicios con razonamiento físico.
- **B.** Validación informática separada de la científica.
- **C.** Código publicado igual al código probado.
- **D.** Controles de las fotos.
- **E.** Pruebas reales de interactividad.
- **F.** Robustez de Quarto y CI.

No se han desarrollado capítulos, problemas científicos, `FIM.jl` ni
prototipos, y no se ha modificado ningún repositorio de origen
(`resistencia@3b2d487` y `resonancia@4491572`, sin cambios).

## 2. Decisiones aplicadas

| Decisión | Resultado |
|:--|:--|
| Licencias MIT y CC BY-SA 4.0 | `LICENSE`, `LICENSE-CONTENIDO` (excluye material de terceros y fotos FOT-xx) y `CITATION.cff`. `AGENTS.md` y README actualizados |
| Workflow de pruebas | `.github/workflows/pruebas.yml`: `push` y `pull_request`, `contents: read`, sin despliegue |
| GitHub Pages | Sigue desactivado. A `publish.yml` se le añaden los pasos de prueba sin tocar su bloqueo |
| Plantilla de capítulo | `plantillas/_capitulo.qmd`, excluida del render |
| Modo clase y plantilla del informe | Pospuestos a la Fase 2 y a P5 |
| Convenio de signos (paso 0b) | Cortante invertido; ejes y ↑, z ← en la sección; FIM coincide con CALFEM en N, V y M. Figura, `convenio-signos.md`, ADR-010, `AGENTS.md`, especificación, B-13 y estudio de CALFEM actualizados. **ADR-010 aceptada el 2026-11-28** |

## 3. Ficheros creados o modificados

### Extensión y configuración

- `_extensions/fim/` (con su contrato en `README.md`):
  - `bloques.lua`;
  - `codigo.lua`;
  - `ejercicios.lua`;
  - `num.lua`;
  - `pregunta.lua`;
  - `estado_capitulo.lua`;
  - `foto.lua` (nuevo).
- `_quarto.yml`:
  - `filters: [fim]`;
  - recursos JS sin tests;
  - exclusión de `plantillas/`, `pruebas/` y de las salidas.
- `_quarto-pruebas.yml`: perfil → `_book-pruebas/`.
- `package.json`, sin dependencias.
- `.gitignore`: `_book-pruebas/` y `_estado-informatico.json`.

### Componentes web

- **Ejercicios:**
  - `assets/js/ejercicios-core.js` y `ejercicios.js` (adaptados);
  - tests copiados y nuevos (`ejercicios-fim.test.js`);
  - `test/dom-falso.js`.
- **Contraste:** `assets/js/contraste.test.js`.
- **Estilos:**
  - `assets/css/fim.css`: cajas, ejercicios, estado y fotos;
  - tokens nuevos en `fim-claro.scss` y `fim-oscuro.scss`.

### Datos, temario y plantillas

- `data/fotos.yml`: catálogo público, sin imágenes.
- `temario.toml`: 5 sesiones de 240 min con actividades tipificadas
  (evaluación formativa, docencia, problemas, práctica Julia, defensa y
  descanso) y 30 h autónomas.
- `plantillas/_capitulo.qmd`.
- Página de pruebas:
  - `pruebas/componentes.qmd`;
  - `pruebas/preguntas-prueba.yml`;
  - `pruebas/_versiones-pruebas.yml`;
  - `pruebas/fixtures/ejemplo_codigo.py`.
- `tests/fixtures/referencia/componentes.json`, con datos sintéticos.

### Scripts

| Script | Qué hace |
|:--|:--|
| `comprobar_temario.py` | Valida el temario |
| `jpeg_seguro.py` | Estructura, limpieza, validación y orientación EXIF de los JPEG |
| `derivar_fotos.py` | Genera los derivados locales de las fotos |
| `estado_informatico.py` | Escribe el estado de comprobación de CI |
| `ejecutar_tests_js.mjs` | `npm test` sin comodines de la shell |
| `revisar_componentes.mjs` | Pruebas en Chrome real |
| `check_site.py` (ampliado) | Imágenes, fotos y salidas anidadas |

### Pruebas (`tests/`)

- `test_comprobar_temario.py`
- `test_ejemplo_codigo.py`
- `test_extension_quarto.py`: renders reales, contrato estricto y
  configuración.
- `test_fotos.py`: solo JPEG sintéticos.
- `test_validacion_separada.py`

### Documentación

- `AGENTS.md`: estado, comandos, licencias y convenio.
- `README.md`.
- `planificacion/procedencia.md`: R-01…R-14.
- Convenio de signos y ADR-010.
- Este informe.

## 4. Cómo se ha atendido cada ajuste

- **A · Ejercicios con razonamiento físico.** El contrato admite:
  - tolerancias absoluta y relativa;
  - coma decimal y notación científica escrita (`3,07·10^-2`, `10⁻²`);
  - unidades de una tabla SI cerrada, con conversión (`12 500 N` vale como
    `12,5 kN`);
  - preguntas conceptuales;
  - **diagnóstico por error esperado**: signo (convenio u orientación),
    unidades (10^±3k), factor, valor erróneo concreto y caso genérico;
  - solución explicada y razonamiento.

  Las entradas vacías, no numéricas o con unidad desconocida o incompatible
  no gastan intento.
- **B · Dos estados independientes.**
  - El científico y editorial lo asigna una persona en `_versiones.yml`.
  - El informático lo genera CI en `_estado-informatico.json`.
  - El recuadro dice expresamente que superar las pruebas no valida la
    formulación.
  - Un test impide que cualquier script escriba `aprobado-docente`.
- **C · Código reproducible.**
  - `codigo.lua` solo muestra regiones de ficheros existentes y falla si no
    las encuentra.
  - Un test exige que cada fichero mostrado esté citado en algún test. El
    ejemplo de la página de pruebas se ejecuta en `test_ejemplo_codigo.py`.
- **D · Fotos.**
  - Solo se admiten JPEG.
  - La limpieza respeta la estructura (SOI, segmentos, SOS…EOI): elimina
    APP1–APP15 (EXIF, XMP, ICC, IPTC) y COM y conserva APP0.
  - El resultado se valida y `sips` lo vuelve a leer.
  - **Se detectó y corrigió un problema real:** FOT-01 tiene orientación
    EXIF 8 y al quitar el EXIF quedaba girada. Ahora se lee la orientación y
    se giran los píxeles antes de limpiar.
  - Por defecto se muestra la alternativa textual; la imagen solo aparece
    con `FIM_FOTOS_LOCALES=1`.
  - `check_site.py` rechaza originales, derivados en un render no local y
    cualquier JPEG con metadatos.
  - Los tests usan solo JPEG sintéticos.
- **E · Pruebas funcionales reales.** `revisar_componentes.mjs` recorre la
  página renderizada por Quarto en Chrome real (DevTools y WebSocket nativo
  de Node) y comprueba:
  - entradas vacías, no numéricas, unidad desconocida o incompatible;
  - cuatro diagnósticos;
  - límite de tolerancia;
  - acierto con otra unidad;
  - reinicio con teclado;
  - Tab y foco visible;
  - opción incorrecta con marca de texto;
  - V/F razonado;
  - etiquetas accesibles y regiones vivas;
  - alternativa de foto;
  - recursos solo locales;
  - consola sin errores.
- **F · Configuración.**
  - Un test renderiza con Quarto 13 contratos mal formados y comprueba que
    **todos hacen fallar el render**. Quarto, por defecto, registraba el
    error y terminaba con éxito: se corrigió haciendo que la extensión salga
    con código 1.
  - Otros tests comprueban que filtros y shortcodes se ejecutan (marcas en
    el HTML), que las rutas resuelven en el libro y en el perfil, y que el
    libro no publica pruebas, plantillas, tests ni fotos.
  - **Se detectó y corrigió un segundo problema:** el patrón de recursos
    copiaba `_book-pruebas/` dentro de `_book/`.
  - `npm test` funciona en Node 26 y con `sh`.

## 5. Pruebas realizadas (2026-11-28, macOS, Quarto 1.10.19, Node 26, Python 3.15)

| Comprobación | Resultado |
|:--|:--|
| `python3 -m unittest discover -s tests` | 40 pruebas superadas; incluyen renders reales; la derivación con `sips` solo se ejecuta en macOS |
| `npm test` | 50 pruebas superadas: núcleo, DOM, ampliaciones FIM y contraste AA en los dos temas |
| `python3 scripts/comprobar_temario.py` | 5 × 240 = 1200 min; 30 h autónomas |
| `quarto render` + `check_site.py` | OK; el libro sigue con solo `index.qmd` |
| `quarto render --profile pruebas` + `check_site.py _book-pruebas` | OK |
| `node scripts/revisar_componentes.mjs` | 19/19 comprobaciones en Chrome real |
| Render local con fotos (`FIM_FOTOS_LOCALES=1`) | Imágenes sin metadatos; FOT-01 con la orientación correcta |
| Render sin la variable | Alternativa textual; ninguna foto en el sitio |
| Revisión manual (navegador integrado) | Escritorio claro y móvil oscuro (375 px) sin desbordamiento |
| YAML de workflows y perfiles | Válido |

**No verificado todavía:**

- **CI en GitHub:** no se ha hecho push. La primera ejecución confirmará
  Chrome y Node 22 en `ubuntu-latest`.
- **Lectores de pantalla reales:** solo se han revisado las etiquetas y los
  atributos ARIA.

## 6. Limitaciones

- Derivar las fotos requiere macOS (`sips`). En CI no hay fotos, por
  diseño.
- La tabla de unidades es cerrada y pequeña. Ampliarla (mm², mm⁴, kN/m…)
  requiere cambiar `UNIDADES` en JS y Lua, con sus tests.
- `revisar_componentes.mjs` usa los Chrome/Chromium instalados; si no hay
  ninguno, falla con un mensaje claro.
- La comprobación «código mostrado = código probado» busca el nombre del
  fichero en los tests. No garantiza que el test cubra la región concreta.
- Las cajas y los ejercicios no se han probado todavía con contenido docente
  real, porque no hay capítulos.
- `code/python/.gitkeep` sigue en el repositorio. Por ADR-001 ya no habrá
  código docente en Python; se puede retirar cuando lo decidas.

## 7. Pendiente

1. ~~Confirmar la figura del convenio de signos~~: confirmada el 2026-11-28;
   ADR-010 aceptada.
2. ~~Plano de la estructura transversal (E04)~~: resuelto el 2026-11-28
   (ADR-012).
   - Plano y–z con x como eje de seguimiento.
   - Sistema computacional 2D X₂D = −z, Y₂D = y.
   - Verificado numéricamente: 16/16 comprobaciones, incluida la coincidencia
     con `beam2s` de CALFEM.
   - Especificación, convenio, benchmarks (B-21 a B-24) y `AGENTS.md`
     actualizados.
3. Revisar este informe y autorizar los commits. El push y la primera
   ejecución de CI requieren tu autorización.
4. Siguiente paso propuesto, de la valoración del profesor: aprobar ADR-010
   y desarrollar un **capítulo de referencia** con un problema mecánico real,
   probado analítica y computacionalmente. Es la Fase 2 o P4, que necesita
   autorización.
