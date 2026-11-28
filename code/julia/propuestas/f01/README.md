# Propuesta F01 · Tensiones, deformaciones y constitutivas (`TensionesF01`)

Propuesta **autónoma** de la línea F01 (oleada 1, `planificacion/oleada-1.md`
§4) para que la línea Núcleo la integre en `code/julia/FIM.jl/src/tensiones.jl`
(hito **N1b**). F01 no escribe en `FIM.jl`. Cuando el contenido esté en
`FIM.jl`, esta carpeta se retira y el capítulo y `generar_f01.jl` pasan a usar
la API integrada.

- **Estado científico:** `borrador-ia`.
- **Dependencias:** solo la biblioteca estándar (`LinearAlgebra`; `Test` y
  `Random` para las pruebas). Julia ≥ 1.10, probado con 1.12.3.
- **Unidades:** SI coherente (Pa, m, adimensional, rad, J/m³).

## Ejecutar las pruebas

Desde la raíz del repositorio:

```sh
julia --project=code/julia/propuestas/f01 -e 'using Pkg; Pkg.test()'
# o, sin Pkg:
julia --project=code/julia/propuestas/f01 code/julia/propuestas/f01/test/runtests.jl
```

## API propuesta

Nombres de ADR-011: español, sin tildes ni caracteres no ASCII en la API
pública, `snake_case`. Argumentos con letras griegas solo como nombres
posicionales internos.

| Función | Contenido | Origen |
|:--|:--|:--|
| `es_simetrica`, `normalizar` | Utilidades | `Resistencia.Tensiones` (adaptadas) |
| `vector_tension(σ, n)` | Cauchy, `t = σ n̂` | `traccion` |
| `componentes_plano(σ, n)` | `(t, sigma_n, tau, tau_vec)` | `componentes_plano` (claves ASCII) |
| `matriz_rotacion_ejes`, `es_ortogonal`, `rotar_tensor` | Cambio de base `A' = Q A Qᵀ` | `matriz_rotacion_ejes`, `rotar` |
| `principales`, `principales_cubica` | Valores y direcciones principales; contraste por la cúbica | Idem |
| `invariantes`, `esferico_desviador` | Invariantes y descomposición | Idem |
| `circulos_mohr`, `tau_max` | Mohr 3D (solo verificación en F01) | Idem |
| `tensor_deformaciones(H)`, `tensor_giro(H)` | `ε = (H + Hᵀ)/2`, `ω = (H − Hᵀ)/2` | Nueva |
| `alargamiento_unitario`, `distorsion_angular`, `deformacion_volumetrica` | Interpretación de ε | Nueva |
| `deformaciones_roseta_rectangular` | Roseta 0°/45°/90° | Nueva |
| `comprobar_elasticas(E, nu)` | Validación con mensaje razonado (incluye E y ν intercambiados) | Nueva |
| `constantes_lame`, `modulo_cortante`, `modulo_volumetrico`, `modulos_desde_lame` | Constantes elásticas | Nueva |
| `tension_desde_deformacion`, `deformacion_desde_tension` | Hooke generalizada (Lamé y flexibilidad) | Nueva |
| `matriz_constitutiva(tipo, E, nu)` | `:tension_plana`, `:deformacion_plana` (3×3) y `:tridimensional` (6×6) | Nueva; equivale a `hooke` de CALFEM |
| `voigt_deformacion`, `voigt_tension` | Notación de Voigt, γ ingenieril | Nueva |
| `deformacion_z_tension_plana`, `tension_z_deformacion_plana`, `tensor_estado_plano` | Componentes fuera del plano y tensor 3D de un estado plano | Nueva |
| `densidad_energia(σ, ε)` | `W = ½ σ:ε` | Nueva |

### Diferencias con CALFEM (`hooke(ptype, E, v)`)

- Mismo orden de Voigt en 3D: `[xx, yy, zz, xy, xz, yz]`, con γ ingenieril.
- La deformación plana devuelve 3×3 (CALFEM: 4×4 con σz); σz se recupera con
  `tension_z_deformacion_plana`. No se incluye el caso axisimétrico.
- El tipo es un `Symbol`, no un entero.

### Lo que se ha suprimido respecto a `Resistencia.Tensiones`

`octaedricas`, `admisible`, `clasificar_estado`, `componentes_desde_principales`
y `tension_desde_principales`: pertenecen al estudio de la tensión en un punto,
previo del Bloque II, y F01 no los usa. Se pueden añadir si otro capítulo los
necesita.

## Pruebas (`test/runtests.jl`)

Cada bloque contrasta con una referencia **independiente** de la
implementación:

- constantes elásticas frente a la forma cerrada a mano, la identidad
  `K = λ + 2μ/3` y la ida y vuelta Lamé ↔ (E, ν);
- `G = E/(2(1+ν)) = 80,77 GPa` frente al redondeo de 81 GPa del CTE (se
  comprueba que la diferencia existe y es menor del 0,5 %);
- datos no válidos con mensaje razonado (ν = 0,5, E negativo, E y ν
  intercambiados);
- `matriz_constitutiva`: simetría, definida positiva, límite ν = 0;
- **tensión plana** contrastada con la inversa de la submatriz (x, y, xy) de
  la flexibilidad 3D, `inv(C₃[idx, idx])`, equivalente a condensar εz en la
  rigidez; **deformación plana** con la submatriz de la rigidez 3D;
- **B-01** (`planificacion/benchmarks.md`): principales a ± b y c, invariantes
  y direcciones; **B-02**: energía positiva con estados aleatorios;
- casos físicos: tracción uniaxial (Poisson), presión hidrostática
  (`tr ε = −p/K`), cortante puro (`τ = Gγ`);
- ida y vuelta σ ↔ ε, coherencia con Voigt y energía positiva en 20 estados
  aleatorios con semilla fija;
- cinemática: giro rígido infinitesimal sin deformación, `H = ε + ω`,
  galga a 45°;
- roseta: inversión frente a un tensor conocido;
- tensor común de `resistencia` en SI (principales exactos 60, 20 y −40 MPa,
  plano (1, 2, 2)/3 con valores exactos), principales por la cúbica,
  invariantes tras un giro;
- estado biaxial igual: τ_max fuera del plano en tensión plana y σz ≠ 0 en
  deformación plana.

Las tolerancias se justifican al principio del fichero de pruebas.

## Procedencia (para `planificacion/procedencia.md`, que escribe la coordinadora)

| Campo | Valor |
|:--|:--|
| Repositorio | `resistencia` (https://github.com/me1catrr/resistencia) |
| Commit | `3b2d487a5d065c80adf300a224f02261cb1ee3df` |
| Archivo | `Resistencia.jl/src/Tensiones.jl` |
| Licencia | MIT, © 2026 Rafael Castro Triguero |
| Cambios | MPa·mm → SI; nombres ASCII de ADR-011 (`traccion` → `vector_tension`, `rotar` → `rotar_tensor`, claves `sigma_n`, `tau`); tolerancia de `es_simetrica` relativa sin suelo 1 (vale para deformaciones); supresión de funciones no usadas; funciones nuevas de deformaciones y constitutivas |

## Notas para la integración (N1b)

1. Copiar las funciones a `src/tensiones.jl` y exportarlas desde `FIM`.
2. Llevar `test/runtests.jl` a las pruebas de `FIM.jl`, cambiando
   `using TensionesF01` por `using FIM`.
3. Añadir los tests de signos y unidades que exige el contrato N1b.
4. Avisar a F01 para cambiar `generar_f01.jl` y las regiones `codigo` del
   capítulo a la API integrada; después, retirar esta carpeta.
