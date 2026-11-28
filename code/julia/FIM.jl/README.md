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
| `src/referencia.jl` | `escribir_referencia`, `leer_referencia`, `diferencias_referencia` y `CONVENCIONES` |
| `src/tensiones.jl` | Tensor de tensiones, deformaciones, constantes elásticas, Hooke generalizada y `matriz_constitutiva` (≈ `hooke` de CALFEM: Voigt con γ ingenieril; deformación plana 3×3); integrado de la propuesta de F01 (N1b) |
| `scripts/comprobar_referencias.jl` | Reproducibilidad de los JSON (lo ejecuta la CI) |
| `test/` | Infraestructura (N0), tensiones de la propuesta F01 y signos y unidades (N1b) |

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
