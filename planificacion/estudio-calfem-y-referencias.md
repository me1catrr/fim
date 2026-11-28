# Estudio metodológico: CALFEM y referentes Julia para `FIM.jl`

Fase 0 · Fecha de consulta: 2026-11-27 · Estado: `borrador-ia`, pendiente de revisión del profesorado.
Investigación de solo lectura (API de GitHub, PyPI y documentación oficial); no se ha instalado ni ejecutado ningún paquete.
Relación con el Plan Maestro: CALFEM MATLAB y CALFEM Python son documentación de referencia (metodología, algoritmos, ejemplos y resultados), que se adapta a Julia cuando hace falta (ADR-001, revisión del 2026-11-28); Asap.jl, Ferrite.jl, Gridap.jl y Pluto.jl, referentes en Julia; `FIM.jl`, la biblioteca docente propia (ADR-001, ADR-009). Lo no comprobado se marca **«no verificado»**.

## 1. CALFEM MATLAB

### 1.1 Origen y licencia

| Dato | Valor | Fuente |
|---|---|---|
| Significado | *Computer Aided Learning of the Finite Element Method* | https://github.com/CALFEM/calfem-python (README, «Background») |
| Institución | Division of Structural Mechanics, Lund University; desarrollo «since the late 70's» | https://calfem-matlab-manual.readthedocs.io/en/latest/ |
| Licencia | MIT; «Copyright (c) 1992-2022 Division of Structural Mechanics» | https://github.com/CALFEM/calfem-matlab/blob/master/LICENSE |
| Versión | `3.6.3` (release 2023-01-09; último push 2023-01-09). `fem/Contents.m` declara «Version 3.6 2022-01-14» | https://github.com/CALFEM/calfem-matlab/releases , https://github.com/CALFEM/calfem-matlab/blob/master/fem/Contents.m |
| Libro de referencia | *CALFEM – A finite element toolbox, version 3.4*, Studentlitteratur, 2004, 265 pp., ISBN 9789188558237. Autores: P. E. Austrell, O. Dahlblom, J. Lindemann, A. Olsson, K.-G. Olsson, K. Persson, H. Petersson, M. Ristinmaa, G. Sandberg, P.-A. Wernberg | https://lup.lub.lu.se/record/928599 |
| Artículo docente | Ristinmaa, Sandberg, Olsson, «CALFEM as a Tool for Teaching University Mechanics», *Int. J. Innovation in Science and Mathematics Education* 5(1), 2000 (DOI no mostrado) | https://openjournals.library.sydney.edu.au/CAL/article/view/6135 |

El manual web (Read the Docs) firma «The authors», fecha «Lund, January 2026» y se declara *work in progress* (https://calfem-matlab-manual.readthedocs.io/en/latest/). La compatibilidad con Octave aparece en resultados de búsqueda de la web de LTH, pero la página redirige y **no se ha verificado**.

### 1.2 Estructura del repositorio (rama `master`)

Fuente: árbol vía API de GitHub, https://github.com/CALFEM/calfem-matlab

- `fem/` (106 ficheros): funciones del núcleo.
- `examples/` (19): guiones de ejemplo.
- `str_fl_int/` (16): interacción fluido–estructura (`fsi_*`, `aco*`, `cp*`).
- Manuales PDF en la raíz: `calfem-3.6-manual-full.pdf` (≈1,0 MB) y `calfem-3.6-manual-bar-beam.pdf` (≈0,65 MB, subconjunto de barras y vigas), enlazados en el README: https://github.com/CALFEM/calfem-matlab/blob/master/calfem-3.6-manual-full.pdf y https://github.com/CALFEM/calfem-matlab/blob/master/calfem-3.6-manual-bar-beam.pdf (no descargados; contenido **no verificado**).

### 1.3 Organización de funciones (nombres reales)

Agrupación tomada de `fem/Contents.m` (URL anterior):

| Grupo | Funciones existentes |
|---|---|
| Material | `hooke`, `mises`, `dmises` |
| Muelle | `spring1e`, `spring1s` |
| Barra | `bar1e`, `bar1s`, `bar1we`, `bar1ws` (apoyo elástico), `bar2e`, `bar2s`, `bar2ge`, `bar2gs` (no lineal geométrica), `bar3e`, `bar3s` |
| Viga | `beam1e`, `beam1s`, `beam1we`, `beam1ws`, `beam2e`, `beam2s`, `beam2te`, `beam2ts` (Timoshenko), `beam2we`, `beam2ws`, `beam2ge/gs`, `beam2gxe/gxs`, `beam2de/ds` (dinámica), `beam3e`, `beam3s` |
| Sólidos/flujo | `plante/plants/plantf`, `planqe`, `planre`, `plantce`, `plani4e/s/f`, `plani8e/s/f`, `soli8e/s/f`, `flw2te`, `flw2qe`, `flw2i4e`, `flw2i8e`, `flw3i8e`… |
| Sistema estático | `assem`, `coordxtr`, `eigen`, `extract_ed`, `insert`, `red`, `solveq`, `statcon` (+ `sparse_assem`) |
| Gráficos | `eldraw2`, `eldisp2`, `dispbeam2`, `secforce2`, `scalfact2`, `scalgraph2`, `eliso2`, `elflux2`, `elprinc2` (+ `eldraw3`, `eldisp3`, `beam2crd`) |

Correcciones a la lista del encargo: **no existe `beam2t`** (es `beam2te`/`beam2ts`) ni **`extract`** (solo `extract_ed`); `coordxtr` sí existe.

Convención (código fuente):

- **Sufijo `e`** = matriz elemental; **`s`** = esfuerzos/tensiones; el dígito indica dimensión espacial.
- `bar2e(ex,ey,ep,eq)`: `ex=[x1 x2]`, `ey=[y1 y2]`, `ep=[E A]`, `eq=[qX]` → `Ke` (4×4), `fe`. Construye `Kle` local y `G`, y devuelve `Ke=G'*Kle*G` (https://github.com/CALFEM/calfem-matlab/blob/master/fem/bar2e.m).
- `beam2e`: `ep=[E A I]`, `eq=[qX qY]` en ejes locales; Euler–Bernoulli con axil, 6×6 (https://github.com/CALFEM/calfem-matlab/blob/master/fem/beam2e.m).
- `assem(edof,K,Ke,f,fe)`: suma por indexación `K(t,t)=K(t,t)+Ke`, con `t=edof(:,2:n)`; **la primera columna de `Edof` es el número de elemento** (https://github.com/CALFEM/calfem-matlab/blob/master/fem/assem.m).
- `solveq(K,f,bc)`: `bc=[gdl valor]`; particiona y resuelve `K(fdof,fdof)\(f(fdof)-K(fdof,pdof)*dp)`; reacciones `Q=K*d-f` (https://github.com/CALFEM/calfem-matlab/blob/master/fem/solveq.m). Sin inversa explícita ni detección previa de singularidad.
- `bar2s(ex,ey,ep,ed,eq,n)` → `es` (N en `n` puntos), `edi`, `eci` (https://github.com/CALFEM/calfem-matlab/blob/master/fem/bar2s.m).

### 1.4 Ejemplos (los que existen)

Fuente: `examples/Contents.m` y cabeceras de cada guion, https://github.com/CALFEM/calfem-matlab/tree/master/examples

| Ejemplo | Qué resuelve | Fase FIM |
|---|---|---|
| `exs_spring` | Sistema de 3 muelles; «Introduction to the basic steps in the finite element method» | F04 inicio |
| `exs_bar2` | Celosía plana | F04 |
| `exs_bar2_la` | Celosía con bucles | F04 |
| `exs_bar2_lb` | Celosía con bucles y `coordxtr` | F04 |
| `exs_beam1` | Viga biapoyada | F02/F04 |
| `exs_beam2` | Pórtico plano con diagramas | F04 |
| `exs_beambar2` | Estructura mixta barra–viga | F04/F05 |
| `exs_flw_temp2`, `exs_flw_diff2` | Flujo de calor 1D; difusión 2D | F05 (analogía) |
| `exd_beam2_m/_t/_tr/_b` | Modal y transitorio de pórtico | fuera de alcance |
| `exn_bar2g`, `exn_bar2m`, `exn_beam2g`, `exn_beam2g_b` | No linealidad geométrica/material, pandeo | ampliación |

No hay serie `exs1…exs8` en este repositorio. La gradación es: muelles → celosía «a mano» → bucles → extracción de coordenadas → vigas → pórticos → mixtas.

### 1.5 Filosofía docente

El guion del usuario explicita cada paso: topología, `K=zeros`, matrices elementales, `assem`, `solveq`, `extract_ed`, esfuerzos (véase `exs_spring.m`, https://github.com/CALFEM/calfem-matlab/blob/master/examples/exs_spring.m). El artículo de 2000 subraya la transparencia entre fenómeno físico, modelo matemático, MEF e implementación, frente a programas comerciales (https://openjournals.library.sydney.edu.au/CAL/article/view/6135).

## 2. CALFEM Python

| Dato | Valor | Fuente |
|---|---|---|
| Licencia | MIT, «Copyright (c) 2018-2026 Division of Structural Mechanics» | https://github.com/CALFEM/calfem-python/blob/master/LICENSE |
| Paquete | `pip install calfem-python`; versión **3.6.16** (PyPI, 2026-10-04); Python ≥ 3.9 | https://pypi.org/project/calfem-python/ , https://github.com/CALFEM/calfem-python/blob/master/pyproject.toml |
| Mantenimiento | Activo: último commit y release `v3.6.16` el 2026-10-04 | https://github.com/CALFEM/calfem-python/releases |
| Autor declarado en `pyproject` | Jonas Lindemann | `pyproject.toml` (URL anterior) |
| Dependencias obligatorias | `gmsh`, `matplotlib`, `numpy`, `scipy`, `tabulate` | `pyproject.toml` |
| Extras | `plotly`, `io` (meshio), `vedo`, `vtk`, `pyvtk`, `qtpy`/`pyside6`/`pyqt6`, `visvis` (obsoleto) | https://github.com/CALFEM/calfem-python/blob/master/README.md |
| Documentación | https://calfem-for-python.readthedocs.io/en/latest/ ; manual actualizado https://calfem-python-manual.readthedocs.io/en/latest/ («January 2026», *work in progress*) | README |

`calfem.core` solo importa NumPy y SciPy (https://github.com/CALFEM/calfem-python/blob/master/src/calfem/core.py), pero `pip` instalará `gmsh` igualmente al ser dependencia declarada. Que funcione con `--no-deps` más NumPy/SciPy es **no verificado**.

### Equivalencia de API (de `core.py`, `vis_mpl.py` y ejemplos)

| Aspecto | MATLAB | Python |
|---|---|---|
| Importación | ruta MATLAB | `import calfem.core as cfc`, `import calfem.vis_mpl as cfv` |
| `Edof` | con columna de nº de elemento | **sin** esa columna; gdl **numerados desde 1** (`exs_spring.py`, `exs_bar2_lb.py`) |
| Ensamblaje | `K=assem(Edof(i,:),K,Ke)` (copia) | `cfc.assem(edof[i,:],K,Ke)` **modifica `K` en el sitio** y lo devuelve; acepta matrices dispersas |
| Contorno | `bc=[gdl valor]` | `cfc.solveq(K,f,bc_dofs,bc_vals)`; valores nulos por defecto |
| Extracción | `extract_ed` | `cfc.extract_ed` (alias de `extract_eldisp`) |
| Coordenadas | `coordxtr` | `cfc.coordxtr` (alias de `coord_extract`); `cfc.create_dofs` genera la matriz `Dof` |
| Gráficos | `eldraw2`, `dispbeam2`, `secforce2`… | mismos nombres en `calfem.vis_mpl` |

Fuentes: https://github.com/CALFEM/calfem-python/blob/master/examples/exs_spring.py , https://github.com/CALFEM/calfem-python/blob/master/examples/exs_bar2_lb.py , https://github.com/CALFEM/calfem-python/blob/master/src/calfem/vis_mpl.py

Ejemplos: los `exs_*`, `exd_*`, `exn_*` replican los de MATLAB; se añaden `exm_*` (malla con Gmsh), `exs_flw_temp1.py`, cuadernos `exs_beam1.ipynb`, `exs_beam2.ipynb` (https://github.com/CALFEM/calfem-python/tree/master/examples). Hay `tests/test_examples.py` con salidas de referencia (`tests/example_outputs.py`), útil como patrón para verificación cruzada.

## 3. Referentes Julia

Datos de licencia y versión obtenidos de la API de GitHub el 2026-11-27.

| Paquete | Licencia | Versión | Propósito y nivel | Qué tomar como referente |
|---|---|---|---|---|
| **Asap.jl** — https://github.com/keithjlee/Asap.jl (verificado) | MIT (© 2021 Keith JL) | v1.6.0 (2026-11-26) | Celosías y pórticos 3D por método directo de rigidez, diferenciable; nodos siempre con 6 gdl, `planarize!` para 2D; agnóstico de unidades. DOI Zenodo en README: 10.5281/zenodo.10581559 | Separación **definición / análisis / resultados**; detección automática de gdl inactivos (evitar singularidades); recuperación de esfuerzos a lo largo de la barra; docstrings con dimensiones. No sirve para enseñar el ensamblaje: lo oculta tras `solve!` |
| **Ferrite.jl** — https://github.com/Ferrite-FEM/Ferrite.jl | MIT | v1.7.0 (2026-09-04) | Caja de herramientas MEF de nivel intermedio: el usuario escribe el bucle de elementos | Para F05: `DofHandler` (`add!`, `close!`, `celldofs`), `CellValues` (`reinit!`, `shape_gradient`, `getdetJdV`), `allocate_matrix`, `start_assemble`/`assemble!`, `ConstraintHandler`/`Dirichlet`/`apply!` (https://ferrite-fem.github.io/Ferrite.jl/stable/tutorials/heat_equation/) |
| **Gridap.jl** — https://github.com/gridap/Gridap.jl | MIT | v0.20.11 (2026-11-18); JOSS DOI 10.21105/joss.02520 | Formulación débil casi literal (`∫(∇(v)⋅∇(u))*dΩ`), sin bucles de usuario | Solo como «horizonte» de F05: `Triangulation`, `Measure`, `TestFESpace`/`TrialFESpace`, `AffineFEOperator` (https://gridap.github.io/Tutorials/stable/pages/t001_poisson/) |
| **Pluto.jl** — https://github.com/fonsp/Pluto.jl | MIT | v1.1.0 (2026-10-27) | Cuadernos reactivos; ficheros `.jl` puros; exportación HTML/PDF | Cuadernos de exploración paramétrica («predicción antes de simular»). Su integración con Quarto (`execute.enabled: false`) **no verificada** |

## 4. Mapeo de nombres CALFEM → `FIM.jl`

> **Decisión del profesor (2026-11-27, ADR-011):** nomenclatura descriptiva en español con correspondencia explícita con CALFEM; una sola implementación. La tabla siguiente incorpora los nombres acordados (`rigidez_viga2d`, `esfuerzos_viga2d`, `extraer_desplazamientos`, `matriz_constitutiva`). Los esfuerzos de `FIM.jl` siguen el [convenio de signos](convenio-signos.md): coinciden con CALFEM en N, V y M, sin conversión (ADR-010, 2026-11-28).

**Opción propuesta: identificadores en español sin tildes, `snake_case`, patrón `<magnitud>_<elemento><dim>`, con `!` para funciones que mutan.**

Justificación:

1. El libro, la notación y la evaluación están en español; un nombre legible (`rigidez_barra2d`) es autodocumentado frente al críptico `bar2e`.
2. La conexión con CALFEM y MATLAB (asignatura de destino) se garantiza con una **tabla de correspondencia documentada**, no con alias. Dos API paralelas duplican pruebas y confunden.
3. Se evitan tildes y `ν`/`θ` en nombres públicos por portabilidad de teclado. Se pueden admitir como argumentos con palabra clave.
4. Los tipos irán en `CamelCase` (`Nodo`, `Barra2D`) si se necesitan; en F02–F04 se priorizan funciones puras sobre matrices, como CALFEM.

| Concepto | CALFEM MATLAB | CALFEM Python | FIM.jl propuesto | Cap. |
|---|---|---|---|---|
| Rigidez de muelle | `spring1e` | `cfc.spring1e` | `rigidez_muelle(k)` | F04 |
| Fuerza en muelle | `spring1s` | `cfc.spring1s` | `fuerza_muelle(k, ue)` | F04 |
| Barra 1D | `bar1e` / `bar1s` | `cfc.bar1e` / `bar1s` | `rigidez_barra1d` / `esfuerzos_barra1d` | F02, F04 |
| Matriz local de barra | (interna) | (interna) | `rigidez_local_barra(E, A, L)` | F04 |
| Transformación | (interna, `G`) | (interna) | `transformacion_barra2d(ex, ey)` | F04 |
| Barra 2D | `bar2e` / `bar2s` | `cfc.bar2e` / `bar2s` | `rigidez_barra2d` / `esfuerzos_barra2d` | F04 |
| Viga E–B (solo flexión) | `beam1e` / `beam1s` | `cfc.beam1e` / `beam1s` | `rigidez_viga1d` / `esfuerzos_viga1d` | F02, F04 |
| Viga espacial | `beam3e` / `beam3s` | `cfc.beam3e` / `beam3s` | `rigidez_viga3d` / `esfuerzos_viga3d` (ampliación) | — |
| Viga-pórtico plano | `beam2e` / `beam2s` | `cfc.beam2e` / `beam2s` | `rigidez_viga2d` / `esfuerzos_viga2d` | F04 |
| Cargas equivalentes (barra) | `fe` de `bar2e` | ídem | `cargas_nodales_equivalentes_barra2d(…)` | F04 |
| Cargas equivalentes (viga) | `fe` de `beam2e` | ídem | `cargas_nodales_equivalentes_viga2d(…)` | F04 |
| Viga Timoshenko | `beam2te` / `beam2ts` | `cfc.beam2te` / `beam2ts` | `rigidez_timoshenko2d` (ampliación) | F05 |
| Numeración de gdl | matriz `Dof` manual | `cfc.create_dofs` | `numerar_gdl(nnodos, gdl_por_nodo)` | F04 |
| Topología | `Edof` (con nº) | `edof` (sin nº, base 1) | `topologia::Matrix{Int}` (sin nº, base 1) | F04 |
| Coordenadas | `coordxtr` | `cfc.coordxtr` | `coordenadas_elementos(topologia, coord, gdl)` | F04 |
| Ensamblaje | `assem` | `cfc.assem` | `ensamblar!(K, gdl_e, Ke)` y `ensamblar!(K, f, gdl_e, Ke, fe)` | F04 |
| Resolución | `solveq(K,f,bc)` | `cfc.solveq(K,f,dofs,vals)` | `resolver(K, f, gdl_prescritos, valores) -> (u, r)` | F04 |
| Extracción | `extract_ed` | `cfc.extract_ed` | `extraer_desplazamientos(topologia, u)` | F04 |
| Condensación | `statcon` | `cfc.statcon` | `condensar(K, f, gdl_retenidos)` | F03, F04 |
| Constitutiva | `hooke(ptype,E,v)` | `cfc.hooke` | `matriz_constitutiva(:tension_plana, E, nu)` | F01, F05 |
| Triángulo CST | `plante` / `plants` | `cfc.plante` / `plants` | `rigidez_cst` / `tensiones_cst` | F05 |
| Dibujo | `eldraw2`, `dispbeam2`, `secforce2` | `cfv.eldraw2`… | `datos_deformada`, `datos_diagrama` (datos para JS/Quarto; gráfico opcional) | F04 |

`resolver` debe particionar (`K_ff \ (f_f - K_fp*u_p)`, sin inversa), comprobar antes simetría, gdl no restringidos con rigidez nula y rango o condicionamiento, y emitir un mensaje razonado de mecanismo.

## 5. Lecciones metodológicas para FIM

1. **Formato de ayuda uniforme.** CALFEM usa cabecera fija: firmas → `PURPOSE` → `INPUT` (con significado físico) → `OUTPUT` (con dimensiones de matriz) → autoría y fecha (`bar2e.m`, `assem.m`). Python lo traduce a *docstrings* NumPy (`core.py`). En Julia: docstring con firma, hipótesis, ejes y signos, unidades SI, dimensiones y un `jldoctest` con caso manual.
2. **Gradación.** Muelles → celosía explícita → bucles → coordenadas → vigas → pórticos → mixto (§1.4). FIM puede seguir esa escalera y anteponer en F02–F03 la resolución energética o por flexibilidad del mismo problema, para contrastarla.
3. **Del cálculo matricial al MEF.** CALFEM aplica el mismo ciclo (elemental → `assem` → `solveq` → `extract_ed` → `*s`) a barras, calor y sólidos (`flw2te`, `plante`). Es el puente natural hacia F05 y enlaza con `DofHandler`/`assemble!` de Ferrite.
4. **Recuperación de esfuerzos.** `bar2s`/`beam2s` devuelven N, V, M (con el mismo convenio de signos que FIM desde el 2026-11-28; ADR-010) en `n` puntos y ejes locales, más desplazamientos interpolados (`edi`) y abscisas (`eci`). FIM debe hacer lo mismo y verificar el equilibrio de cada barra y de los nudos.
5. **Qué evitar** (observado en las fuentes):
   - `exs_bar2_lb.m` calcula `[Ex,Ey]=coordxtr(...)` y luego llama a `bar2s(ex(i,:),ey(i,:),…)` en minúsculas: inconsistencia que fallaría en una sesión limpia (https://github.com/CALFEM/calfem-matlab/blob/master/examples/exs_bar2_lb.m).
   - `examples/Contents.m` cita `exs_flw_temp1`, pero el fichero es `exs_flw_temp2.m`, cuya cabecera dice «exs_flw1».
   - En `exs_spring.m`, el elemento 1 usa `Ke2` (`ep2=2k`): numeración confusa que la versión Python reordena.
   - Semántica distinta de `assem` (copia en MATLAB, mutación en Python) y de `Edof` (con o sin columna de número): documentarlo explícitamente en FIM.
   - `solveq` no avisa de matrices singulares ni de mecanismos.

## 6. Riesgos y licencias

| Recurso | Enlazar | Reproducir o adaptar | Atribución |
|---|---|---|---|
| Código y ejemplos CALFEM MATLAB/Python | Sí | Permitido por MIT, **conservando el aviso de copyright y la licencia** en copias o «substantial portions» | «Adaptado de CALFEM (`exs_bar2`), © 1992-2022 Division of Structural Mechanics, Lund University, licencia MIT» |
| Manuales PDF y Read the Docs | Sí | Licencia propia **no verificada**: no copiar texto ni figuras | Cita bibliográfica |
| Libro Studentlitteratur 2004 | Cita | No reproducir | Ref. completa (§1.1) |
| Asap, Ferrite, Gridap, Pluto | Sí | MIT; preferible usarlos como referencia o dependencia, no copiar código | Aviso MIT si se copia |

Riesgos:

- **Licencia de FIM.** El repositorio FIM no tiene licencia. Si se incorpora código CALFEM sustancial, hay que incluir el aviso MIT, y eso requiere decisión del propietario. Recomendación: **reimplementar desde la formulación** (las matrices de barra y viga son estándar), citar CALFEM como inspiración metodológica y adaptar solo datos de ejemplos (geometría, cargas) con atribución.
- **CALFEM como documentación** (ADR-001, revisión del 2026-11-28). El código MATLAB y Python de CALFEM se lee como referencia y lo necesario se adapta a Julia. Sus resultados se usan como valores de contraste guardados con procedencia:
  - salidas publicadas, o
  - ejecuciones del equipo docente con `calfem-python==3.6.16` anotado.

  Ni el alumnado ni los tests de FIM dependen de instalar CALFEM.
  - `gmsh` es dependencia obligatoria (instalación pesada).
- **Inestabilidad de versiones.** CALFEM MATLAB está sin actividad desde 2023 y los manuales web siguen en revisión (enero 2026). Asap se publicó el día anterior a la consulta. Citar versión y fecha de consulta.
- **No verificado:** compatibilidad con Octave; contenido de los PDF; licencia del manual; DOI del artículo de 2000; integración Pluto–Quarto; funcionamiento de `calfem.core` sin `gmsh`.
