# Informe de cierre de la Fase 0 (documental)

Fecha: 2026-11-27 · Estado: **pendiente de revisión científica del profesor**.
No se ha hecho commit, push ni ningún cambio en GitHub Pages.

## 1. Alcance ejecutado

Según el Plan Maestro v3 (§9): solo documentación, gobernanza, identidad y
protección de `privado/` y `planificacion/`. No se han implementado
capítulos, prototipos ni código científico, no se han instalado
dependencias y no se ha modificado ningún otro repositorio.

## 2. Documentos generados

| Documento | Contenido | Estado |
|:--|:--|:--|
| [plan-maestro.md](plan-maestro.md) | Plan v3 con las correcciones finales | Aprobado |
| [especificacion-colector.md](especificacion-colector.md) | Ejes, eje y ángulo de seguimiento, componentes, geometría, material, hipótesis, apoyos, cargas, precisión óptica, evolución E00–E05 | Borrador para revisión |
| [convenio-signos.md](convenio-signos.md) + [figura](figuras/convenio-signos.svg) | Ejes, acciones nodales frente a esfuerzos internos, equilibrio, correspondencia con CALFEM | Propuesta (ADR-010) |
| [benchmarks.md](benchmarks.md) | 20 casos B-xx con tolerancias abs+rel | Especificado |
| [derivaciones/b13-brazo-tirante.md](derivaciones/b13-brazo-tirante.md) + [figura](figuras/b13-brazo-tirante.svg) | Flexibilidad, energía, casos límite, rigidez y verificación numérica preliminar | Borrador verificado numéricamente |
| [correspondencia-curricular.md](correspondencia-curricular.md) | Datos de las cinco guías, hallazgos, matriz tema a tema (ERM-II, CDE → F01–F05 → CAE), competencias, carga y decisiones propuestas | Completa con las cinco guías (incluida FIM 655002); decisiones 6–10 pendientes |
| [estudio-calfem-y-referencias.md](estudio-calfem-y-referencias.md) | CALFEM MATLAB y Python, Asap, Ferrite, Gridap, Pluto; nombres de `FIM.jl` | Borrador |
| [inventario-reutilizacion.md](inventario-reutilizacion.md) | resistencia, resonancia, juliado, claudedo, leanlab: copiar, adaptar, referencia o desde cero | Borrador |
| [fuentes-historia-datos.md](fuentes-historia-datos.md) | H-01…H-27, T-01…T-14, D-01…D-08, G-01…G-06 con URL y estado | Borrador |
| [lean-formalizaciones.md](lean-formalizaciones.md) | L-01…L-13 con nombres de Mathlib vistos en la documentación | Borrador, nada compilado |
| [procedencia.md](procedencia.md) | Registro (vacío: no se ha copiado nada) y estados de validación | Plantilla |
| [adr/](adr/README.md) | ADR-001…011 | Ver índice |
| `AGENTS.md` / `CLAUDE.md` | Instrucciones canónicas; `CLAUDE.md` importa `@AGENTS.md` | Vigente |
| `index.qmd`, `_quarto.yml`, `README.md` | Identidad del Bloque III · Fundamentos de Ingeniería Estructural (renombrado el 2026-11-28 según la guía) y ejercicio vertebrador en la portada | Vigente |
| `scripts/check_site.py` + test | Rechaza `privado/` y `planificacion/` en `_book/` | Vigente |
| `assets/css/fim.css`, `fim-claro.scss`, `fim-oscuro.scss` | Estética renovada el 2026-11-28: temas claro y oscuro (según la preferencia del usuario); cabecera con esquema original del colector; ruta F00–F05; tarjetas numeradas. Además: tablas desplazables en móvil y foco visible | Vigente |
| `scripts/check_site.py` (ajuste) | Acepta el id repetido de las hojas alternativas claro/oscuro de Quarto (solo `<link class="quarto-color-scheme…">`); test añadido | Vigente |

## 3. Comprobaciones realizadas

- `python3 -m unittest discover -s tests -v`: 11 tests superados (2 nuevos).
- `quarto render` (Quarto 1.10.19) sin errores; `python3 scripts/check_site.py`: OK.
- Ficheros señuelo en `privado/` y `planificacion/`: no aparecen en `_book/`
  ni en `search.json`; una fuga simulada hace fallar el comprobador.
- Navegador (375 px y escritorio): sin desbordamiento horizontal, sin errores
  de consola, foco visible con teclado en el índice lateral y en la barra
  lateral, tabla de la portada desplazable en móvil.
- Aritmética: cinco sesiones de 240 min (1200 min) y 30 h autónomas (3 + 2,5 + 24,5), confirmadas el 2026-11-28.
- Enlaces relativos de los documentos de planificación: todos válidos.
- B-13: solución por flexibilidad frente a rigidez en Julia 1.12.3 (script
  externo al repositorio), con error relativo ≤ 4·10⁻¹⁵, equilibrio global,
  Clapeyron y casos límite.
- Convenio de cortante y flector de CALFEM comprobado en el código fuente de
  `beam2s.m`.
- Guías 280002, 280003, 101251, 655013 y 655002 (FIM) (curso 2026/27) leídas desde
  `privado/`, que Git ignora (`.gitignore`, `/privado/`) y no aparece en
  `_book/`. Se resumen sin citas extensas ni datos personales.

## 4. Decisiones del profesor recogidas (2026-11-27)

1. Licencias **aceptadas en principio**: MIT para código (también Lean) y
   CC BY-SA 4.0 para textos, ejercicios y figuras originales; terceros con su
   licencia. Ficheros de licencia: tras la confirmación definitiva.
2. Convenio de signos de ERM-I/ERM-II con conversión documentada a CALFEM;
   aprobación solo tras revisar la figura (ADR-010, propuesta).
3. Nomenclatura de `FIM.jl` en español con correspondencia CALFEM (ADR-011,
   aceptada en principio).
4. (2026-11-28) El alumnado de Electricidad y Electrónica ha cursado ERM-I
   (280002). Su temario es la referencia de los previos de F00.
5. (2026-11-28) No se profundiza en la torsión. En E04, J del tubo de
   torsión es un dato y k_φ ≈ GJ/ℓ una hipótesis docente.
6. (2026-11-28) F05 incorpora el método de Galerkin en «Durante», a partir de
   los trabajos virtuales de F02, y la integración de Gauss–Legendre en
   «Después». La sesión sigue siendo de 240 min.
7. (2026-11-28) El pandeo queda solo como profundización voluntaria (F05,
   «Para profundizar»).
8. (2026-11-28) Julia es el único lenguaje docente. Todo lo programado en
   MATLAB, Python o similares (CALFEM incluido) sirve de documentación y se
   adapta a Julia cuando el curso lo necesita. ADR-001, `AGENTS.md` y
   Plan §4 y §7 actualizados.
9. (2026-11-28) El bloque adopta la denominación de la guía oficial:
   **Bloque III · Fundamentos de Ingeniería Estructural**, con el subtítulo
   editorial «Del sólido deformable al Método de los Elementos Finitos».
   Bloque I es Termodinámica y Fluidos; Bloque II, Máquinas.
10. (2026-11-28) Carga del bloque: **20 h presenciales y 30 h autónomas**.
    Reparto: F00 3 h, preparación 5 × 30 min y trabajo posterior
    3,5 + 4,5 + 4,5 + 6 + 6 h. Actualizados el Plan §1, `AGENTS.md`, la
    portada y la correspondencia §6.
11. (2026-11-28) Fotografías propias de La Africana (FOT-01…05):
    - se renderizan con referencia a la central;
    - **nunca deben estar en el repositorio** ni poder descargarse desde él;
    - **se guardan solo en la carpeta local** (sin repositorio privado ni
      servidor externo).

    Por tanto, aparecen en los renders locales y en clase. En Pages se ve la
    alternativa textual.
12. (2026-11-28) Se mantienen F01 (Elasticidad y Medio Continuo) y F05
    (introducción al MEF), aunque amplían el programa oficial. Las
    tipologías estructurales se hacen explícitas en F00 y F02.
13. (2026-11-28) Evaluación: las secciones E00–E05 del informe son los
    medios de ejecución práctica (16 %) y su presentación y defensa en
    clase, los medios orales (17 %). Nota mínima 5 en cada instrumento.
14. (2026-11-28) E00–E04 son individuales; **E05 se elabora y se presenta
    en grupo**, con preguntas individuales en la defensa. El tamaño de los
    grupos lo fija el profesor.

## 5. Cuestiones pendientes

1. **Guía de FIM (655002), incorporada el 2026-11-28**
   ([correspondencia-curricular.md](correspondencia-curricular.md) §2 bis y
   §7, decisiones 6–10). Todas resueltas:
   - ~~Numeración y nombre~~: resuelta el 2026-11-28; se adopta «Bloque
     III · Fundamentos de Ingeniería Estructural», como en la guía.
   - ~~Horas~~: resuelta el 2026-11-28; 20 h presenciales y 30 h
     autónomas (reparto en la correspondencia, §6).
   - ~~Alcance~~: resuelta el 2026-11-28; se mantienen F01 y F05 y las
     tipologías estructurales se hacen explícitas en F00 y F02.
   - ~~Evaluación~~: resuelta el 2026-11-28; el informe E00–E05 es la
     ejecución práctica (16 %) y su defensa en clase, los medios orales
     (17 %).
   - ~~Trabajo en grupo~~: resuelta el 2026-11-28; solo E05 en grupo.
2. **Fotografías propias de La Africana** (FOT-01…05;
   [fuentes-historia-datos.md](fuentes-historia-datos.md), parte E).
   - ~~Publicación~~: resuelta el 2026-11-28. Solo en local: en Pages se
     muestra la alternativa textual. Nunca en el repositorio.
   - Los derivados sin EXIF, el componente de figura y las comprobaciones se
     implementan en la Fase 1.
3. Decisiones derivadas de las guías
   ([correspondencia-curricular.md](correspondencia-curricular.md) §7):
   - ~~asignatura previa del alumnado~~: resuelta el 2026-11-28, ERM-I
     (280002);
   - ~~torsión uniforme~~: resuelta el 2026-11-28; no se profundiza y J se da
     como dato;
   - ~~Galerkin y Gauss–Legendre en F05~~: resuelta el 2026-11-28 (Galerkin
     en «Durante», Gauss–Legendre en «Después»);
   - ~~pandeo como profundización~~: resuelta el 2026-11-28;
   - ~~puente MATLAB/Octave~~: resuelta el 2026-11-28; Julia es el único
     lenguaje docente y el código en otros lenguajes es documentación
     (ADR-001 revisado).
4. Revisión científica de la especificación del colector, especialmente el
   eje de seguimiento (e_g = η_G), los apoyos de E04 (muelle k_φ) y la
   progresión E00–E05.
5. ~~Aprobación del convenio de signos~~: aceptado el 2026-11-28 (ADR-010;
   cortante según +ȳ en la cara positiva, ejes y ↑ y z ← en la sección).
6. Revisión de la derivación de B-13 y contraste con CALFEM (Fase 2).
7. Fuentes pendientes: cotas de SENERtrough, zona eólica de Posadas (CTE),
   práctica de situar el eje cerca del centro de gravedad, Mohr (1874),
   Clapeyron (1857).
8. ~~Confirmación definitiva de las licencias~~: confirmadas el 2026-11-28
   (`LICENSE`, `LICENSE-CONTENIDO`, `CITATION.cff`; Fase 1).

## 6. Propuesta para la Fase 1 (infraestructura, sin capítulos)

Requisitos previos: confirmación de licencias y aprobación del convenio de
signos (afecta a cajas, ejemplos y tests).

1. Extensión `_extensions/fim/` con `codigo.lua`, `bloques.lua` y su CSS, más
   un perfil de pruebas que no toque `book.chapters`.
2. Motor de ejercicios con tolerancias (núcleo, interfaz y filtro) y sus tests
   en Node.
3. *Shortcodes* `num` y `pregunta` leyendo `data/referencia/`.
4. Filtro de estado de validación por página.
5. Validador del temario: 240 min por sesión, sin generar páginas vacías.
6. Pruebas añadidas al workflow, que sigue bloqueado para publicar.
7. Registro de cada pieza copiada en `procedencia.md`.
