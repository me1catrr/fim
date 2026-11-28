# Referencias externas: CALFEM (B-07 y B-24)

Procedimiento reproducible para generar `data/externos/calfem/b07.json` y
`b24.json`. Son salidas de `calfem-python` **3.6.16** que sirven de
**contraste independiente** de `FIM.jl` en los benchmarks B-07 y B-24
(`planificacion/benchmarks.md`).

**Qué es y qué no es:**

- Es un **script de infraestructura**, no código docente: el alumnado no lo
  usa y los tests de FIM leen los JSON sin Python ni CALFEM.
- CALFEM **no es dependencia de FIM**. Su código es documentación (ADR-001);
  aquí solo se guardan sus salidas como datos, con versión y procedencia.
- Autorización del profesor del 2026-11-28 para ejecutarlo en una sesión
  aislada, con un entorno virtual temporal **fuera del repositorio**.

## Casos

| Benchmark | Caso | Origen de los datos | Funciones de CALFEM |
|:--|:--|:--|:--|
| B-07 | `exs_bar2`: celosía de 3 barras | `examples/exs_bar2.py` | `bar2e`, `assem`, `solveq`, `extract_ed`, `bar2s` |
| B-07 | `exs_beam2`: pórtico con carga repartida | `examples/exs_beam2.py` | `beam2e`, `assem`, `solveq`, `extract_ed`, `beam2s` |
| B-24 | `brazo_b22` y `brazo_b22_invertido` | ADR-012 §4 (brazo de B-22) | `beam2e`, `assem`, `solveq`, `extract_ed`, `beam2s` |

- Los ficheros de CALFEM se toman del commit `dc7d250` (etiqueta `v3.6.16`)
  de <https://github.com/CALFEM/calfem-python>, con su SHA-256 fijado en el
  script.
- Los datos de los ejemplos se transcriben en el script. `generar` comprueba
  la transcripción de dos maneras:
  - ejecuta el ejemplo original sin gráficos y exige el mismo resultado;
  - lo compara con las salidas publicadas en `tests/example_outputs.py`,
    con 5 cifras significativas.

## Regenerar

Requisitos: `python3.11` o `uv` en el `PATH`, y red para instalar el paquete
y descargar los ejemplos. `TMP` es cualquier carpeta **fuera** del
repositorio.

```sh
python3 scripts/referencias_externas/calfem_b07_b24.py crear-venv "$TMP/venv-calfem"
python3 scripts/referencias_externas/calfem_b07_b24.py descargar-fuente "$TMP/fuente-calfem"
"$TMP/venv-calfem/bin/python" scripts/referencias_externas/calfem_b07_b24.py generar --fuente "$TMP/fuente-calfem" --fecha AAAA-MM-DD
"$TMP/venv-calfem/bin/python" scripts/referencias_externas/calfem_b07_b24.py comprobar
```

- `crear-venv` usa `python3.11 -m venv` o, si no existe, `uv venv --python 3.11`
  (un CPython gestionado por uv; no toca el Python del sistema). Después
  instala `calfem-python==3.6.16`, que exige Python ≥ 3.9.
- `generar` se niega a ejecutarse con otra versión de CALFEM. Antes de
  escribir, comprueba los convenios con casos mínimos de solución manual y
  contrasta la transcripción con el ejemplo oficial.
- `comprobar` regenera en memoria y compara con los JSON versionados, con la
  **tolerancia de reproducibilidad** (rtol = 10⁻⁹ sobre la escala de cada
  bloque). Es distinta de la tolerancia de verificación científica que
  usará el test de `FIM.jl`.
- Al cambiar el script hay que regenerar los JSON, porque guardan su huella
  SHA-256 (`metadatos.huella_generador`).
  `tests/test_referencias_externas.py` lo comprueba.

## Convenios (comprobados, no supuestos)

- **Ejes y gdl:**
  - ejes locales: x̄ de i a j; ȳ = x̄ girado +90°;
  - gdl numerados desde 1, por nudos: (u_X, u_Y, φ), con giro antihorario;
  - `edof` sin columna de número de elemento.

  Coinciden con `numerar_gdl` y `gdl_elemento` de `FIM.jl`.
- **Esfuerzos:** N = EA·ū′, V = −EI·v̄‴ y M = EI·v̄″, con las mismas
  definiciones que ADR-010 y **sin conversión**. M cambia de signo al
  invertir i→j (ADR-012 §4).
- **B-24:** se resuelve en el sistema computacional 2D de ADR-012
  (X₂D = −z, Y₂D = y). La vuelta a físicos (u_y, u_z, θ_x) = (u_Y, −u_X, φ)
  es la única conversión del script y se guarda aparte, en
  `derivados_adr012`.

El bloque `metadatos.comprobacion_convenios` de cada JSON recoge los casos
de verificación de los convenios:

- elemento vertical (ejes locales);
- voladizo con V = −P, M_i = −PL, flecha PL³/3EI y reacciones;
- inversión de la conectividad;
- tracción en `bar2s` y `beam2s`;
- biapoyada con carga repartida: dV/dx̄ = −q_ȳ y dM/dx̄ = −V.

## Licencia

Datos adaptados de calfem-python, «Copyright (c) 2018-2026 Division of
Structural Mechanics», licencia MIT
(<https://github.com/CALFEM/calfem-python/blob/dc7d250bb7502a45f1b407b9cbc9c7bcc1a00b90/LICENSE>).
El script es código propio de FIM (MIT).
