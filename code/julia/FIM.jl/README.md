# FIM.jl

Biblioteca docente en Julia del Bloque III de FIM (*Del sólido deformable
al Método de los Elementos Finitos*). Núcleo mínimo de ADR-009, que crece
por hitos (`planificacion/oleada-1.md` §3).

- **Estado:** `borrador-ia`, pendiente de revisión del profesorado.
- **Requisitos:** Julia ≥ 1.10; solo biblioteca estándar.
- **Unidades:** SI coherente (N, m, Pa, rad). Ninguna función convierte
  unidades.
- **Convenios:** signos de ADR-010 y sistemas de referencia de ADR-012.
- **Nombres:** español, sin tildes, `snake_case`, `!` si mutan (ADR-011).

## Uso

Desde la raíz del repositorio:

```sh
julia --project=code/julia/FIM.jl -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
julia --project=code/julia/FIM.jl code/julia/FIM.jl/scripts/comprobar_referencias.jl
```

El segundo comando regenera `data/referencia/*.json` con los scripts de
`code/julia/referencia/generar_*.jl` y comprueba que no cambian respecto
de `HEAD` (ADR-002).

## Contenido

| Fichero | Contenido |
|:--|:--|
| `src/referencia.jl` | `escribir_referencia`, `leer_referencia`, `diferencias_referencia` y `CONVENCIONES` (ADR-002) |
| `src/tensiones.jl` | Tensor de tensiones, deformaciones, constantes elásticas, Hooke generalizada y `matriz_constitutiva` (≈ `hooke` de CALFEM: Voigt con γ ingenieril; deformación plana 3×3); integrado de la propuesta de F01 (N1b) |
| `src/elementos.jl` | Muelle, barra articulada y viga-pórtico 2D: geometría, transformación, rigidez local y global y cargas nodales equivalentes (uniformes o, desde N4, función de x̄ con Gauss) |
| `src/topologia.jl` | `numerar_gdl`, `gdl_elemento`, `coordenadas_elemento`, `ensamblar!`, `extraer_desplazamientos` |
| `src/resolucion.jl` | `resolver` (partición, Cholesky, sin inversas), `diagnosticar_rigidez`, `MecanismoError` |
| `src/esfuerzos.jl` | `esfuerzos_barra2d`, `esfuerzos_viga2d` (ADR-010), con carga uniforme en el vano (con cargas que son función, error: solo valores nodales) |
| `src/verificacion.jl` | `concuerda`, `cota_residuo`, `rtol_resolucion` (tolerancias justificadas) y `pendiente_convergencia` (N4) |
| `src/integracion.jl` | N4 (`planificacion/contrato-n4.md`): `puntos_gauss_legendre` (n = 1–5, forma cerrada), `integrar_gauss`, funciones de forma lineales y de Hermite y sus derivadas (en x̄), `rigidez_local_barra2d_integrada` y `rigidez_local_viga2d_integrada` (A e I número o función) y `energia_deformacion` |
| `src/sistemas.jl` | `coordenadas_2d`, `coordenadas_fisicas`, `desplazamientos_2d`, `desplazamientos_fisicos` (ADR-012: X₂D = −z, Y₂D = y, φ = θ_x) |
| `analiticas/` | Soluciones analíticas **independientes del motor** (no cargan `FIM`) |
| `ejemplos/` | Casos resueltos con la API, probados y aptos para el shortcode `codigo` |
| `scripts/comprobar_referencias.jl` | Reproducibilidad de los JSON (lo ejecuta la CI) |
| `test/` | Infraestructura, tensiones (propuesta F01, signos y unidades), elementos, resolución, esfuerzos, B-13, benchmarks básicos (B-01, B-03, B-04, B-06, B-08) con cargas distribuidas (B-05, B-09 a B-12), pórtico (B-14), sistemas de ADR-012 (B-21 a B-23) e integración y convergencia (G-1 a G-3, B-17, B-26 y B-27) |

## Correspondencia con CALFEM (ADR-011)

Una sola implementación, sin alias. CALFEM se lee como documentación.

| `FIM.jl` | CALFEM | Diferencias |
|:--|:--|:--|
| `rigidez_muelle(k)` | `spring1e(k)` | — |
| `fuerza_muelle(k, ue)` | `spring1s(k, ed)` | N > 0 si el muelle se alarga |
| `rigidez_barra2d(ex, ey; E, A)` | `bar2e(ex, ey, ep)` | E y A con nombre |
| `cargas_nodales_equivalentes_barra2d(ex, ey; qx, n_gauss)` | `fe` de `bar2e(…, eq)` | Carga axial uniforme en ejes locales; desde N4, también función de x̄ (Gauss), sin equivalente en CALFEM |
| `esfuerzos_barra2d(ex, ey, ue; E, A, qx, n)` | `bar2s(ex, ey, ep, ed, eq, n)` | Sin carga, N constante; con `qx` y `n`, N(x̄) |
| `rigidez_viga2d(ex, ey; E, A, I)` | `beam2e(ex, ey, ep)` | — |
| `cargas_nodales_equivalentes_viga2d(ex, ey; qx, qy, n_gauss)` | `fe` de `beam2e(…, eq)` | Cargas uniformes en ejes locales; desde N4, también funciones de x̄ (Gauss), sin equivalente en CALFEM |
| `esfuerzos_viga2d(ex, ey, ue; E, A, I, n, qx, qy)` | `beam2s(ex, ey, ep, ed, eq, n)` | Mismo convenio en N, V y M (ADR-010); solución particular exacta con carga uniforme |
| `transformacion_barra2d`, `transformacion_viga2d` | matriz `G` interna | Pública, por su valor docente |
| `numerar_gdl(nnodos, gdl_por_nodo)` | `create_dofs` (Python) | Base 1, nodo a nodo |
| `gdl_elemento(gdl, nodos; componentes)` | fila de `edof` | Sin número de elemento |
| `coordenadas_elemento(coord, nodos)` | `coordxtr` | Un elemento |
| `ensamblar!(K, gdl_e, Ke)`, `ensamblar!(K, f, gdl_e, Ke, fe)` | `assem` | Modifica K y f (como Python) |
| `resolver(K, f, gdl_prescritos, valores)` | `solveq(K, f, bc)` | Comprueba simetría, rigidez nula y rango; explica el mecanismo |
| `extraer_desplazamientos(gdl_e, u)` | `extract_ed` | — |
| `puntos_gauss_legendre`, `integrar_gauss` (N4, 3.1–3.2) | sin equivalente directo | CALFEM integra numéricamente dentro de sus elementos 2D (`plante`, `flw2te`), sin función pública de cuadratura |
| `funciones_forma_barra`, `derivadas_forma_barra`, `funciones_forma_hermite`, `curvatura_forma_hermite` (3.3–3.4) | sin equivalente directo | Funciones de forma explícitas, en la coordenada local x̄ |
| `rigidez_local_barra2d_integrada`, `rigidez_local_viga2d_integrada` (3.5–3.6) | sin equivalente directo | `bar2e` y `beam2e` usan expresiones cerradas de sección constante |
| `energia_deformacion`, `pendiente_convergencia` (3.8–3.9) | sin equivalente directo | Herramientas de verificación y convergencia |

**Convenio de ejes:** coordenadas en el sistema computacional 2D
(X₂D = −z, Y₂D = y; ADR-012), eje local x̄ de i a j, ȳ = x̄ girado +90°,
giro antihorario positivo.

## Procedencia

- `src/referencia.jl`: escritor JSON adaptado de
  `resistencia/scripts/generar_referencia_e01.jl` (me1catrr/resistencia,
  commit `3b2d487a5d065c80adf300a224f02261cb1ee3df`, MIT, © 2026 Rafael
  Castro Triguero). Cambios descritos en la cabecera del fichero.
- `src/tensiones.jl`: propuesta `TensionesF01` de la línea F01 (me1catrr/fim,
  PR #3, commit `50cbdfe5e83e321bdaf2f5d847511f514047188c`), que a su vez
  adapta `Resistencia.jl/src/Tensiones.jl` de me1catrr/resistencia (commit
  `3b2d487a5d065c80adf300a224f02261cb1ee3df`, MIT).
- Metodología inspirada en CALFEM (Lund University, MIT), leído como
  documentación (ADR-001); no se copia código.
