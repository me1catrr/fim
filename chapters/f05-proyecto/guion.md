# F05 · Introducción al MEF — guion de preparación

Estado: `borrador-ia` · oleada 2, línea **F05 · preparación** · 2026-11-28.
Documento interno en Markdown (no se publica). **No es el capítulo**: fija
el guion, los criterios de E05, las figuras previstas y las dependencias. El
desarrollo empieza cuando F02, F03 y F04 tengan resultados validados y Núcleo
haya entregado N4 (`planificacion/oleada-2.md` §2 y §5, todavía en la rama
`coord/oleada-2`, PR #29, sin fusionar en `main`).

Fuentes de verdad: Plan Maestro §1 (fila F05), §2 (criterios 1–13) y §3;
`temario.toml` (F05); `especificacion-colector.md` §7–§10;
`benchmarks.md`; `estudio-calfem-y-referencias.md`; ADR-001, 002, 007, 010,
012 y 014; `proyecto/plantilla-informe.qmd` (PR #27).

> Aviso fijo: «Secuencia de modelos docentes idealizados; no es un cálculo
> industrial certificado ni reproduce planos constructivos no disponibles».

## 1. Pregunta de la sesión y resultados de aprendizaje

**Pregunta:** ¿Cómo obtener la matriz de rigidez sin una expresión analítica
previa?

Hilo conductor: en F04, **K** de barra y de viga se tomaban de la solución
exacta del elemento. En F05 se obtienen **integrando** a partir de un campo
aproximado; se recupera la misma **K** y, a la vez, se gana un método que
sirve cuando no hay solución analítica (sección variable, cargas no
uniformes, sólidos 2D).

Resultados de aprendizaje (observables; cada uno con su evidencia):

| RA | Al terminar, el alumnado es capaz de… | Evidencia |
|:--|:--|:--|
| RA-1 Funciones de forma | escribir las funciones de forma lineales de barra, comprobar Nᵢ(xⱼ) = δᵢⱼ y ΣNᵢ = 1 y explicar por qué esta última permite el movimiento rígido | microevaluación 5.1; test |
| RA-2 Aproximación de campos | construir u_h(x) = Σ Nᵢ(x) uᵢ, su derivada (matriz **B**) y distinguir el error nodal del error en el interior | interactivo I1; problema 1 |
| RA-3 Formulación débil | obtener la forma débil de la barra desde los trabajos virtuales de F02, identificar condiciones esenciales y naturales y aplicar Galerkin | microevaluación 5.2; problema 1 |
| RA-4 Matrices elementales | calcular **K**ₑ = ∫ **B**ᵀ EA **B** dx y **f**ₑ = ∫ **N**ᵀ q dx, y comprobar que reproducen `rigidez_local_barra2d` y `cargas_nodales_equivalentes_barra2d` de F04; enunciar el resultado análogo para Hermite (viga) | práctica 6.2; test |
| RA-5 Convergencia | medir el error de energía al refinar, estimar la pendiente en log–log (B-17) y justificar cuántos elementos bastan | interactivo I2; práctica 6.3 |
| RA-6 Integración numérica (después) | implementar Gauss–Legendre, justificar el número de puntos (exactitud 2n − 1) e integrar **K** de un elemento de sección variable | E05; defensa |
| RA-7 Aplicación al proyecto | analizar en grupo el colector con cargas y orientaciones, verificarlo (equilibrio, rango, casos límite, E05 → E04 al refinar) e interpretar la precisión óptica | informe E05 y defensa |

## 2. Guiones de tiempo

### 2.1 Antes de clase (30 min)

| Actividad | min |
|:--|--:|
| Lectura breve: del PTV en fuerzas virtuales (F02) al PTV en desplazamientos virtuales y a la «mejor aproximación»; la pregunta de la sesión | 12 |
| Ficha histórica (Courant y el elemento finito; §6) | 8 |
| Test diagnóstico (5 preguntas: PTV, energía, **K** de barra de F04, integral de un polinomio, error relativo) | 10 |
| **Total** | **30** |

### 2.2 Sesión presencial (240 min)

Bloques de `temario.toml`: evaluación formativa 10 · docencia 40 ·
problemas 40 · descanso 20 · práctica Julia 100 · defensa 30.

| # | Actividad | Tipo | min |
|:--|:--|:--|--:|
| 1 | Activación: «¿de dónde salía **K** en F04?» (una pregunta, respuesta en el diagnóstico) | evaluacion-formativa | 2 |
| 2 | Teoría I: 5.1 aproximación de campos y funciones de forma; 5.2 forma débil y Galerkin desde el PTV (2 microevaluaciones) | docencia | 20 |
| 3 | Problema resuelto 1: barra con carga lineal q₀x/L con 1 y 2 elementos, a mano (B-17) | problemas | 15 |
| 4 | Interactivo I1: aproximación de campos (predecir → experimentar → interpretar) | problemas | 8 |
| 5 | Teoría II: 5.3 matrices elementales por integración (barra; para Hermite se dan las Nᵢ y **B** = d²**N**/dx² sin deducirlas, porque las usa el trabajo posterior); 5.4 convergencia y error de energía (2 microevaluaciones) | docencia | 20 |
| 6 | Interactivo I2: convergencia log–log | problemas | 7 |
| 7 | Problema resuelto 2 (E05): brazo de canto variable, ¿cuántos elementos? | problemas | 10 |
| 8 | Descanso | descanso | 20 |
| 9 | Práctica Julia: 6.1 especificación y predicción (10); 6.2 **K**ₑ y **f**ₑ por integración frente a F04 (25); 6.3 estudio de convergencia B-17 (25); 6.4 errores sembrados y tests (10); 6.5 arranque de E05 en grupo: plan del modelo, reparto, test «E05 → E04» (30) | practica-julia | 100 |
| 10 | Verificación y defensa del trabajo posterior de F04 (E04, individual) | defensa | 30 |
| 11 | Autoevaluación final | evaluacion-formativa | 8 |
| | **Total** | | **240** |

Comprobación por tipo: 2 + 8 = 10; 20 + 20 = 40; 15 + 8 + 7 + 10 = 40; 20;
100; 30. Suma 240.

Microevaluación prevista (1–5 min, dentro de los minutos anteriores):
5.1 «¿qué Nᵢ no es válida?» (partición de la unidad); 5.2 «detecta el error
del ingeniero»: término de contorno con signo cambiado, o mantenido en Γ_u
(las funciones de prueba se anulan donde u está prescrito, así que el
término de contorno solo actúa donde la condición es natural), o u
prescrito tratado como fuerza; 5.3 cálculo con unidades de un término de **K**ₑ;
5.4 predicción de la pendiente antes de I2, declarando la magnitud
(U − U_h, pendiente 2). Valores esperados desde el JSON
(`fuente=`), sin puntuación.

### 2.3 Trabajo posterior (6 h = 360 min, en grupo)

| Bloque | Contenido | min |
|:--|:--|--:|
| Gauss–Legendre | Puntos y pesos para n = 1–3; exactitud 2n − 1; integrar **K** de barra con A(x) lineal (1 punto exacto) y de viga con I(x) cúbica (BᵀB cuadrático × I cúbico = grado 5 → 3 puntos); vector de peso propio ρgA(x): barra N lineal × A lineal = grado 2 → 2 puntos, Hermite N cúbica × A lineal = grado 4 → 3 puntos; tests frente a la integral exacta | 60 |
| Convergencia aplicada | Brazo de canto variable: n elementos prismáticos (I evaluada en el centro de cada elemento) frente a elementos con integración de Gauss; referencia analítica del voladizo de canto variable con carga en el extremo (B-27 propuesto en `contrato-n4.md`); malla muy fina o Richardson solo para el modelo completo del colector; pendientes esperadas 4 (Gauss exacto) y 2 (prismático) | 45 |
| Análisis final del colector | Modelo E05 sobre la malla de `geometria_colector`: peso propio, espejos, orientación θ (barrido), viento idealizado (si hay coeficientes D-04 seleccionados), sensibilidad a k_φ; precisión óptica: error de pendiente relativo δ = φ_apoyo − φ_central con desviación ≈ 2δ (§9 de la especificación) y, aparte, el giro φ_central del conjunto como error de seguimiento (desviación ≈ φ, porque el receptor gira con él; factor pendiente de fuente) | 105 |
| Comprobaciones | Equilibrio global; simetría y rango; mecanismo con k_φ = 0; E05 → E04 al refinar; límites de E03; unidades; signos ADR-010 y ejes ADR-012; órdenes de magnitud frente a D-01/D-02 | 60 |
| Conclusiones e informe | Sección E05 de la plantilla, render reproducible, tabla de verificaciones, registro del uso de IA y de la autoría de cada parte | 60 |
| Preparación de la defensa | Ensayo de la exposición; cada integrante prepara las preguntas del §4.3 | 30 |
| **Total** | | **360** |

### 2.4 Correspondencia con la plantilla de 10 apartados

| # | Apartado | Contenido previsto en F05 |
|:--|:--|:--|
| 01 | Objetivos | RA-1 a RA-7 (§1) |
| 02 | Antes de clase | §2.1; ficha histórica 1 (§6) |
| 03 | Fundamentos y formulación | 5.1 aproximación de campos y funciones de forma · 5.2 forma débil y Galerkin · 5.3 matrices elementales por integración · 5.4 convergencia |
| 04 | Experimentación interactiva | I1 (aproximación), I2 (convergencia); I3 y F05-07 como apoyo del trabajo posterior |
| 05 | Problemas resueltos | PR1 barra con carga lineal (B-17); PR2 brazo de canto variable (E05) |
| 06 | Programación científica | Práctica 6.1–6.5 (§2.2) |
| 07 | Trabajo posterior | §2.3 y sección E05 de la plantilla, en grupo |
| 08 | Autoevaluación | 8 min al final; preguntas conceptuales y numéricas con valores del JSON |
| 09 | Para profundizar | Ver abajo |
| 10 | Referencias | H-18, H-19, H-21–H-26, T-06; CALFEM (`exs_bar2`, `exs_beambar2`, `plante`); Ferrite.jl y Gridap.jl (versiones del estudio de CALFEM) |

**Para profundizar** (voluntario, no computa en la carga): deducción
completa de la matriz de Hermite y de su vector de carga consistente
(B-18); viga de Timoshenko y bloqueo por cortante; triángulo CST
(`rigidez_cst`) como avance de la elasticidad plana de F01; el mismo bucle
de elementos en Ferrite.jl (`DofHandler`, `CellValues`, `assemble!`) y la
forma débil literal en Gridap.jl, solo como horizonte; Lean 4 (L-10
partición de la unidad, L-11 Hermite, L-12 **K** de barra como integral,
L-13 ensamblaje); pandeo como problema de autovalores (H-05; decisión del
2026-11-28: solo profundización).

## 3. Mapa de dependencias (estado comprobado el 2026-11-28, tercera revisión)

Comprobado con `git fetch`, `gh pr list` y búsqueda en `origin/main`
(tras fusionar #7, #18, #24, #25, #26, #28, #29 y #33) y en los PR abiertos
#31, #32 y #34–#37.

| Necesita F05 | De | Estado comprobado |
|:--|:--|:--|
| Trabajos virtuales y energía potencial (base de 5.2); Rayleigh–Ritz como puente | F02 | PR #32 (borrador). PTV solo en **fuerzas virtuales** (3.5, fuerza unidad); energía potencial total y Rayleigh–Ritz solo en «Para profundizar». Ver §3.1 |
| Números de E02 (brazo aislado) para comparar modelos | F02 + N3 | PR #32: E02 en forma simbólica e interactivo con datos sintéticos, a la espera de N3 |
| Dualidad flexibilidad–rigidez; E03; B-13 | F03 | PR #31 (borrador): 3.6 «del método de flexibilidad al de equilibrio» y contraste con el motor de rigidez (6.3). B-13 en `main` |
| Método directo, ensamblaje, contorno, E04, figuras de malla y deformada; contraste B-07 con CALFEM | F04 | PR #35 (borrador, `feat/f04-rigidez`): E04 con geometría sintética, interactivo y contraste B-07. Anuncia F05 como «el mismo algoritmo con otras matrices elementales» y tests B-15/B-16 en su trabajo posterior. Ver §3.1 |
| `rigidez_local_barra2d`, `rigidez_local_viga2d`, `cargas_nodales_equivalentes_*` (carga **uniforme** solo), `resolver` con diagnóstico de mecanismo, `rigidez_muelle` (k_φ), esfuerzos, transformaciones de ADR-012 (`sistemas.jl`), `escribir_referencia`, `concuerda` | Núcleo | En `main` |
| B-14, B-21–B-23 | Núcleo N2c | **Fusionado** (#18); `b14.json` y `b22.json` en `main` |
| B-07, B-24 (CALFEM) | Núcleo N2d / F04 | Datos de CALFEM fusionados (#26). Contraste definitivo de FIM en el PR #34 (N2d), abierto |
| B-25: voladizo inclinado con peso propio y pesos verticales, con U − U_h exacta | Núcleo N3 | PR #36 (N3), abierto: `b25.json` con salto de energía exacto U − ½**f**ᵀ**u**, contrastado con integración de Gauss exacta. Útil para I2 y E05 |
| N3: `geometria_colector`, propiedades de secciones, masas y centro de gravedad; `data/colector/parametros.toml` | Núcleo | PR #36 (N3), abierto: `gravedad_local`, `propiedades_seccion`, `centroide_geometrico`, `centro_gravedad`, `geometria_colector(; W, f, e_g, n_e, theta, topologia)`, `longitud_arco_parabola`. Sin `data/colector/parametros.toml`. Nada en `main` todavía |
| N4: funciones de forma (lineal y Hermite), Gauss–Legendre, matrices por integración, error de energía | Núcleo | **No existe** |
| B-15, B-16, B-17, B-19, B-20 | Núcleo | Especificados, sin implementar. La tabla de estado de `benchmarks.md` está desactualizada (sigue citando el #15 como pendiente y B-14/B-21–B-24 como sin implementar) |
| Plantilla del informe con sección E05 | Coordinadora | PR #27 abierto |
| Símbolos comunes; `comprobar_figuras.py` | Visual | Símbolos en `main`; `comprobar_figuras.py` en PR #23 (borrador), no en `main` |
| Datos: m_e, coeficientes D-04, rango de θ, k_φ, perfiles | Coordinadora / profesor | Pendientes (`especificacion-colector.md` §11); perfiles con fuente vía `propiedades_seccion` (#36) |
| Eje de giro y par gravitatorio | Profesor / coordinadora | **Decisión del profesor del 2026-11-28, PR #37 abierto:** el eje coincide con el tubo de torsión, no se impone e_g = η_G y M_g(θ) = m g (η_G − e_g) sen θ. Ver §3.2 |

### 3.1 Compromisos que F02 y F03 dejan a F05

Los borradores #31 y #32 remiten a F05 de forma explícita. El capítulo debe
cumplirlo o pedir que se reformule:

1. **F02, 6.1:** «entre nodos, la deformada aproximada no es exacta: lo
   verás en F05». Lo cubre I1 (error nodal frente a interior).
2. **F02, 6.1:** la exactitud nodal del elemento de Hermite «se demuestra en
   F05». En este guion la deducción de Hermite está en «Profundizar». Se
   propone demostrar en «Durante» la exactitud nodal **de la barra** (la
   función de Green de un nudo es lineal a trozos y pertenece al espacio de
   elementos lineales) y **enunciar** el resultado análogo para Hermite,
   con la deducción en «Profundizar». Alternativa: que F02 diga «se
   justifica en F05». Decisión D11.
3. **F02, 3.5:** el PTV aparece solo en fuerzas virtuales. La forma débil
   necesita la forma en **desplazamientos virtuales** (o la estacionariedad
   de Π, que F02 deja en «Profundizar»). F05 debe introducirla en «Antes de
   clase» (lectura breve) y en 5.2, sin suponerla conocida. Decisión D12.
4. **F02, 3.6, y F03, «Para profundizar»:** la energía como punto de
   partida del MEF. Encaja con 5.2–5.4 sin cambios.
5. **F04 (#35), apartados 01 y 3.x:** «el MEF es este mismo algoritmo con
   otras matrices elementales» y su esquema de programa «no cambiará». F05
   lo cumple: 6.2 sustituye solo el paso de **K**ₑ. F04 añade que los
   elementos «serán trozos de un sólido continuo»: en «Durante» solo hay
   elementos 1D, así que esa idea se muestra con la cronología (Clough,
   H-24) y el CST de «Profundizar». Conviene que F04 lo matice o que F05
   lo diga expresamente.

### 3.2 Consecuencias de la decisión sobre el eje de giro (PR #37)

Con e_g ≠ η_G hay un par gravitatorio residual M_g(θ) ≠ 0 para θ ≠ 0:

- **k_φ finito:** el peso gira todo el conjunto un ángulo φ_central ≈
  M_g/k_φ. El error de seguimiento (D10) deja de ser secundario: es un
  resultado central de E05 y depende de θ.
- **k_φ = 0:** para θ ≠ 0 la carga **sí** activa el mecanismo (ya no es
  solo una matriz singular con carga compatible). El caso límite gana
  valor docente; la pregunta de defensa se adapta.
- **Par del accionamiento:** el modelo debe distinguir momento gravitatorio,
  rigidez k_φ y par del accionamiento, como fija la decisión; no se supone
  que k_φ compense el peso.
- **Barrido en θ (I3):** la respuesta ya no es simétrica en θ por el
  término en sen θ; el barrido debe cubrir θ positivos y negativos.

**Propuestas a Núcleo para N4** (nombres orientativos según ADR-011; Núcleo
decide): `funciones_forma_barra`, `funciones_forma_hermite`,
`puntos_gauss_legendre(n)`, `rigidez_barra_integrada`,
`rigidez_viga2d_integrada` (A(x), I(x) variables), `error_energia`.
Cargas consistentes no uniformes (q lineal, para B-17).

**Advertencia para B-17 y E05.** En barra con EA constante por elemento y
elementos lineales, y en viga de Hermite con EI constante por elemento, los
desplazamientos nodales son exactos **para cualquier carga** si el vector
consistente se integra con exactitud. El error nodal solo aparece con
sección variable o con cargas concentradas o integradas de forma
aproximada. En elementos prismáticos la convergencia se mide en energía
(U − U_h = ½‖e‖²_E ∝ h², pendiente 2; ‖e‖_E ∝ h, pendiente 1) o en el
interior y los esfuerzos, nunca en desplazamientos nodales. Por eso «E05
converge a E04» es trivial en pórticos prismáticos, y para E05 se propone
la sección variable (decisión D2).

## 4. Criterios de evaluación de E05 (en grupo)

Marco oficial: ejecución práctica 16 % (informe) y medios orales 17 %
(defensa); nota mínima 5 en cada instrumento; la ponderación interna la fija
el profesor (Plan Maestro §3). Las ponderaciones siguientes son **propuesta**.

### 4.1 Ejecución práctica (informe E05)

| Criterio | Peso propuesto | Nivel suficiente (5) |
|:--|--:|:--|
| Modelo y discretización justificados (hipótesis, clases de dato ADR-007, malla) | 20 % | Malla y apoyos declarados; hipótesis listadas |
| Implementación Julia reproducible con `FIM.jl` | 20 % | El informe se renderiza; código propio limpio, sin inversas |
| Verificación (tabla de la plantilla, B-17, equilibrio, E05 → E04, casos límite) | 25 % | Al menos equilibrio, rango y un contraste con tolerancia justificada |
| Análisis paramétrico (θ, cargas, k_φ) e interpretación, incluida la precisión óptica | 20 % | Barrido de θ con interpretación física |
| Calidad del informe, referencias y registro del uso de IA | 15 % | Fuentes de cada dato; registro de IA completo |

### 4.2 Medios orales (defensa)

Exposición del grupo y **preguntas individuales a cada integrante** para
asegurar autoría y comprensión. Propuesta: 40 % exposición (grupo), 60 %
respuestas individuales; nota oral individual.

### 4.3 Preguntas de defensa

Código: ¿qué hace `ensamblar!` con la tabla de conectividad? ¿Dónde
aparece el jacobiano L/2 en vuestra integración y qué pasa si se olvida?
¿Cuántos puntos de Gauss usáis y por qué? ¿Cómo imponéis el contorno sin
calcular una inversa? ¿Qué ocurre si k_φ = 0 y cómo lo detecta `resolver`?
Con el eje de giro fuera del centro de gravedad (PR #37), ¿qué ocurre
con k_φ = 0 para θ = 0 y para θ ≠ 0? ¿Qué parte del giro del conjunto se
debe a M_g(θ) y cuál absorbería el accionamiento?

Resultados: ¿por qué la flecha depende de θ? ¿Qué nudo controla la
precisión óptica, qué parte del giro es error de pendiente relativo y qué
parte es error de seguimiento? ¿Qué cambia entre E02, E03, E04 y E05 y por
qué? Con el brazo orientado del eje hacia fuera, ¿qué signo tiene M en el
empotramiento y qué fibra (según ȳ) tracciona? ¿Qué cambia si se invierte
i↔j (B-23; ADR-010 y ADR-012)?

Verificación: ¿cómo sabéis que el modelo está bien y no solo que se
ejecuta? ¿Qué pendiente de convergencia esperabais, en qué magnitud
(U − U_h o ‖e‖_E), y cuál habéis medido? ¿Por qué los desplazamientos
nodales no cambian al refinar una barra prismática (ya son exactos)? ¿Qué tolerancia usáis y de qué depende? ¿Qué datos son
hipótesis y cuáles documentados?

## 5. Figuras e interactivos previstos (ADR-014)

| ID | Contenido | Tecnología | Depende de |
|:--|:--|:--|:--|
| F05-01 | Del brazo real al modelo de barra y a la malla (sin fotografía en el repositorio; FOT-03 solo en render local) | SVG propio | N3 |
| F05-02 | Funciones de forma lineales y de Hermite; partición de la unidad | TikZ | — |
| I1 | Aproximación de campos: u exacta frente a u_h con n elementos; error nodal frente a interior | JS + SVG (`assets/js/f05-*.js`), datos JSON | N4 |
| F05-03 | Cadena forma fuerte → débil → Galerkin → sistema discreto | TikZ | — |
| F05-04 | **K**ₑ como integral de **B**ᵀ EA **B** | TikZ | — |
| F05-05 | Cuadratura de Gauss–Legendre: puntos, pesos y cambio a [−1, 1] | TikZ (estática) | — |
| I2 | Convergencia log–log de U − U_h (eje rotulado) con triángulo de pendiente 2 (B-17) | Observable Plot desde JSON | N4 |
| F05-06 | Malla del colector con numeración de nudos y niveles de refinado | SVG generado desde JSON | N3 |
| I3 | Deformada y diagramas N, V, M frente a θ (valores discretos precalculados, ADR-002) | JS + SVG | N3, N4, F04 |
| F05-07 | Precisión óptica: error de pendiente relativo δ (rayo ≈ 2δ) frente a error de seguimiento φ_central, y receptor (umbrales HIP) | SVG interactivo | I3 |
| F05-08 | Herencia de modelos E00 → E05 | SVG propio | — |
| F05-09 | Cronología breve del MEF | SVG propio | §6 verificado |
| F05-10 | Figuras de los problemas 1 y 2 y de la autoevaluación | SVG propio | — |
| F05-11 | Ilustración conceptual opcional (colector bajo viento) | FigureLabs, rotulada como IA, nunca referencial | licencia verificada |

Todas con tokens `--fim-*`, modo claro/oscuro, alternativa textual, 375 px
y ADR-010/012 en lo mecánico.

## 6. Historia prevista (fuentes por verificar; nada se afirma aún)

Ficha 1 · «La idea que cambió el cálculo»: de Ritz y Galerkin a Courant y
al elemento finito. Turner–Clough–Martin–Topp es la ficha de F04 (Plan
Maestro §5): en F05 solo se cita, para no duplicarla (coordinar con F04). Ficha 2 · «Ingeniería en el mundo real» o «Cuando la
ingeniería falla».

| Afirmación que habría que comprobar | Fuente registrada | Estado actual |
|:--|:--|:--|
| Método de Ritz (1909) | H-18 | verificado (cita); versión de 1908 pendiente |
| Método de Galerkin (1915) | H-19 | verificado (sec.); volumen discrepante |
| Courant (1943) usa funciones lineales a trozos sobre triángulos | H-21 | cita verificada; **contenido por comprobar en el texto** |
| Argyris formula los teoremas energéticos en forma matricial (1954–55) | H-22 | cita verificada; contenido por comprobar |
| Turner, Clough, Martin y Topp (1956) obtienen la rigidez de elementos de ala | H-23 | cita verificada; contexto industrial por comprobar |
| Clough acuña «finite element» (1960) | H-24 | verificado (sec.); primaria pendiente |
| Hrennikoff (1941), método de la celosía equivalente | no registrada | **pendiente de registrar y verificar** |
| Análisis MEF del EuroTrough con peso propio y viento | T-06 | verificado |
| Sleipner A (1991): fallo atribuido a un análisis MEF insuficiente | no registrada | **pendiente**; solo usar con fuente técnica primaria |

## 7. Riesgos y decisiones para el profesor

Decisiones:

- **D1 · Defensa de E05.** F05 es la última sesión y sus 30 min de defensa
  corresponden a E04. No hay tramo presencial para defender E05. Opciones:
  sesión extra o tutoría (fuera de las 20 h), o defensa en convocatoria.
- **D2 · Qué se discretiza.** Proponer un brazo de **canto variable**
  (parámetro sintético) para que la convergencia y Gauss tengan sentido;
  Timoshenko y CST quedan en «Profundizar».
- **D3 · Evaluación formativa de 10 min:** 2 min de activación y 8 de
  autoevaluación. ¿Se acepta? Hay una tensión entre documentos: el Plan
  Maestro §2 sitúa el apartado 08 en «Después» y su tabla §1 llama a esos
  10 min «activación», mientras AGENTS.md pide 8–10 min de autoevaluación
  en la sesión. Conviene que la coordinadora armonice ambos textos.
- **D4 · Grupos:** tamaño y formación **antes** de F05, para usar los 30 min
  de arranque de 6.5.
- **D5 · Ponderaciones** del §4 y nota oral individual frente a grupal.
- **D6 · B-20** solo tiene referencia propia y órdenes de magnitud: ¿se
  añade un contraste con CALFEM para un θ?
- **D7 · Datos pendientes** (m_e, D-04, rango de θ, k_φ): si no llegan, se
  usan como parámetros sintéticos declarados.
- **D8 · I3** con valores precalculados (recomendado) frente a un
  resolvedor JS (exigiría contraste JS ↔ Julia).
- **D9 · Fichas históricas:** Courant (recomendada; TCMT queda en F04) y
  EuroTrough o Sleipner, según se verifiquen las fuentes.
- **D10 · Precisión óptica (§9 de la especificación).** Distinguir el error
  de pendiente relativo (≈ 2δ) del giro rígido del conjunto por k_φ finito
  (error de seguimiento, ≈ φ). Propuesta a la coordinadora para precisar la
  §9, con fuente para ambos factores.
- **D11 · Exactitud nodal de Hermite (§3.1, punto 2).** Demostrarla en
  F05 para la barra y enunciarla para la viga, o pedir a F02 que cambie
  «se demuestra» por «se justifica».
- **D12 · PTV en desplazamientos virtuales (§3.1, punto 3).** Introducirlo
  en F05 (Antes y 5.2), o pedir a F02 una frase puente en 3.5.

Riesgos:

- N4 llega tarde (es el hito 5 de 6): F05 no puede cerrarse.
- F02 y F03 están en borrador (#32, #31) y F04 aún no tiene PR: las
  figuras, números y frases heredados pueden cambiar; revisar §3.1 cuando
  se aprueben.
- Confusión por la exactitud nodal (§3): medir en energía.
- 6 h en grupo con informes individuales heterogéneos: fijar qué E04 parte
  el grupo (el de un miembro o el de referencia de `FIM.jl`).
- 100 min de práctica con arranque de grupo: riesgo de no acabar 6.3; 6.5
  puede pasar al trabajo posterior.
