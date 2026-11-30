# ADR-011 · Nomenclatura de `FIM.jl`

- **Estado:** Aceptada en principio por el profesor (2026-11-27). Las firmas
  concretas se fijarán al implementar el núcleo mínimo (ADR-009).

## Decisión

- Nombres **descriptivos en español**, sin tildes, en `snake_case`, con el
  patrón `<magnitud>_<elemento><dimensión>`; `!` en las funciones que
  modifican sus argumentos (convención de Julia); tipos en `CamelCase` solo
  si hacen falta.
- **Una sola implementación**: no se crean alias en inglés ni una API
  paralela. La correspondencia con CALFEM se documenta en una tabla y en cada
  ejemplo del libro que la utilice.

## Correspondencia de referencia

| `FIM.jl` | CALFEM | Función |
|:--|:--|:--|
| `rigidez_muelle` | `spring1e` | Rigidez de muelle |
| `fuerza_muelle` | `spring1s` | Esfuerzo del muelle, k(u_j − u_i) |
| `cargas_nodales_equivalentes_barra2d` | `fe` de `bar2e` | Cargas nodales consistentes de una carga axial repartida (ejes locales) |
| `cargas_nodales_equivalentes_viga2d` | `fe` de `beam2e` | Cargas nodales consistentes de cargas repartidas qx̄, qȳ (ejes locales) |
| `rigidez_barra2d` | `bar2e` | Matriz de rigidez de barra plana |
| `esfuerzos_barra2d` | `bar2s` | Esfuerzo axil de barra plana |
| `rigidez_viga2d` | `beam2e` | Rigidez de elemento de viga-pórtico plano (axil + flexión, 6×6) |
| `esfuerzos_viga2d` | `beam2s` | Recuperación de esfuerzos (mismo convenio que CALFEM en N, V y M: ADR-010, sin conversión) |
| `rigidez_viga3d` | `beam3e` | Elemento espacial (ampliación) |
| `ensamblar!` | `assem` | Ensamblaje (modifica K y f) |
| `resolver` | `solveq` | Resolución por partición, sin inversa, con comprobación previa de mecanismos |
| `extraer_desplazamientos` | `extract_ed` (`extract_eldisp` en Python) | Desplazamientos elementales |
| `matriz_constitutiva` | `hooke` | Matriz constitutiva |

**Funciones de N4** (integración numérica y convergencia, #46,
2026-11-30). No tienen equivalente directo en las funciones de CALFEM que
usa FIM: `bar2e` y `beam2e` dan expresiones cerradas.

| `FIM.jl` | CALFEM | Función |
|:--|:--|:--|
| `puntos_gauss_legendre` | — | Puntos y pesos de Gauss–Legendre, n = 1–5, en forma cerrada |
| `integrar_gauss` | — | Integración de funciones escalares o matriciales en [a, b] |
| `funciones_forma_barra`, `derivadas_forma_barra` | — | Funciones de forma lineales de barra y sus derivadas, en x̄ |
| `funciones_forma_hermite`, `curvatura_forma_hermite` | — | Funciones de forma de Hermite de viga y sus curvaturas, en x̄ |
| `rigidez_local_barra2d_integrada`, `rigidez_local_viga2d_integrada` | — | Rigidez local integrada; A e I pueden ser funciones de x̄ |
| `energia_deformacion` | — | ½ uᵀ K u |
| `pendiente_convergencia` | — | Pendiente log–log del error frente a h y residuo del ajuste |

Las cargas repartidas que son función de x̄ se integran en las
`cargas_nodales_equivalentes_*` existentes (argumento `n_gauss`); con cargas
constantes, el resultado es igual bit a bit que el de N2.

Tabla completa y diferencias de API (topología, numeración, ensamblaje en el
sitio): [estudio de CALFEM](../estudio-calfem-y-referencias.md), §4.
