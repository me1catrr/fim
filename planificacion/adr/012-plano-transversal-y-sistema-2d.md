# ADR-012 · Plano de modelización transversal y sistema computacional 2D

- **Estado:** **Aceptada** (2026-11-28). Decisión del profesor, verificada
  numéricamente antes de cerrarla (§4).
- **Depende de:** ADR-010 (convenio de signos y ejes), que no se modifica.

## Contexto

ADR-010 fija los ejes de dibujo: en la sección, y hacia arriba, z hacia la
izquierda y x hacia el lector. La especificación del colector formulaba los
modelos planos en x–y, con z según el eje de seguimiento. Había que decidir
el plano de la estructura transversal (E04) y cómo resolverla con el cálculo
matricial plano habitual (CALFEM, `FIM.jl`) sin alterar el sistema físico.

## Decisión

1. **Global físico (x, y, z):** x es el eje longitudinal de seguimiento; la
   estructura transversal está en el **plano y–z**; la gravedad es
   (0, −g, 0) y el giro de seguimiento θ es positivo alrededor de +x.
2. **Computacional 2D:** **X₂D = −z, Y₂D = y**, con el giro φ positivo
   alrededor de +x.
   - X₂D apunta a la derecha y Y₂D hacia arriba.
   - X₂D × Y₂D = +x, así que el sistema es dextrógiro y el giro positivo es
     antihorario en el dibujo.
   - Grados de libertad: u_X = −u_z, u_Y = u_y, φ = θ_x.
   - Gravedad: (0, −g).
3. **Local de barra (ADR-010):** x̄ de i a j e ȳ = x̄ girado +90° en el plano
   X₂D–Y₂D. N, V y M con las relaciones de ADR-010.
4. **Signo de M y sentido del elemento:** al invertir i→j se invierte ȳ.
   - N y V se conservan y M cambia de signo.
   - Los diagramas de M se dibujan del lado de la fibra traccionada, que no
     depende del sentido.
   - Por convenio, los brazos se orientan alejándose del eje de seguimiento.
5. **Sin cambios** en las dimensiones geométricas, las condiciones de apoyo
   ni otros acuerdos: el muelle k_φ y el caso base k_φ → ∞.
   - **Revisión del 2026-11-28 (decisión del profesor):** se retira e_g = η_G.
     El eje de seguimiento coincide con el eje del tubo de torsión, detrás del
     vértice. Queda un par gravitatorio M_g(θ) = m g (η_G − e_g) sen θ (con
     G sobre el eje óptico), distinto de la rigidez k_φ y del par de
     accionamiento (especificación §3.2).
   - **Revisión del 2026-11-29 (decisión del profesor):** valor base
     e_g = −0,30 m (HIP). Con G entre el eje y el foco, M_g es
     desestabilizador (θ = 0 es un equilibrio inestable) y lo equilibra el
     accionamiento (especificación §3.2).

## Verificación antes de cerrar la decisión

Script Julia 1.12.3 externo al repositorio, porque la Fase 1 no admite código
científico; se incorporará como test cuando exista `FIM.jl`. Se comprobó un
brazo de 2,8 m inclinado 25°, empotrado en el eje de seguimiento, con dos
pesos verticales P, en el sistema 2D y con el elemento viga-pórtico de
CALFEM.

**Datos del script** (recuperados de su fuente el 2026-11-28; son los que
usa B-22 en `FIM.jl`):

- **Geometría:** L = 2,8 m; α = 25° sobre la horizontal, con el brazo
  **ascendente** y alejándose del eje. Un punto a distancia s del eje está en
  s·L·(−cos α·e_z + sen α·e_y).
- **Cargas:** dos pesos P = 1200 N, en L/2 y en L.
- **Material y sección:** E = 210 GPa; A = 4·10⁻³ m²; I = 2·10⁻⁵ m⁴.
  Son parámetros sintéticos (ADR-007).
- **Resultados de referencia:**
  - M_emp = −P(L/2 + L) cos α = −4567,8 N·m;
  - flecha normal en la punta
    δ = P cos α·[L³/3 + (L/2)²(3L − L/2)/6]/(EI) = 2,487·10⁻³ m.

**Resultado: 16/16 comprobaciones superadas.**

- **Ejes:**
  - el sistema 2D es dextrógiro con normal +x;
  - −z es +X₂D y la gravedad es (0, −g).
- **Giro:** girar θ alrededor de +x equivale a girar θ antihorario en el
  plano X₂D–Y₂D (cuatro ángulos y dos puntos).
- **Equilibrio global** de fuerzas y de momentos alrededor de +x.
- **Contraste con soluciones analíticas:**
  - flecha normal en la punta igual a la analítica del voladizo por
    superposición, 2,487·10⁻³ m;
  - M de empotramiento = −ΣP·d = −4567,8 N·m (tracciona la fibra superior);
  - V = −ΣP·cos α y N = −ΣP·sen α por tramos;
  - salto de V = P·cos α en el nudo cargado;
  - dM/dx̄ = −V.
- **CALFEM:** N, V y M obtenidos con las relaciones de ADR-010 coinciden con
  `beam2s` (N = EA u′, M = EI v″, V = −EI v‴), sin conversión.
- **Orientación del elemento:** al invertir i→j, N y V se conservan, M cambia
  de signo y la fibra traccionada (en globales) no cambia.
- **Vuelta a globales:** u_x = 0 y u_y < 0 en la punta.

## Consecuencias

- La especificación del colector (§3.1, §3.2, §3.3, §6, §7 y §8) se ha
  actualizado. Las fórmulas de la cinemática y de la gravedad en (ξ, η) no
  cambian, porque se escriben en el sistema computacional 2D.
- Los benchmarks B-21 a B-24 (`benchmarks.md`) convierten esta verificación
  en pruebas de `FIM.jl`. La coincidencia con CALFEM se comprobará por casos
  de referencia, no se supondrá.
- En F04 y F05 la distinción entre sistema físico, computacional y local es
  materia docente: transformación de coordenadas y ensamblaje.

## Criterios de revisión

Revisar si un modelo tridimensional (fuera del núcleo) exige otro sistema
computacional, o si alguna figura o dato de las fuentes usa otra orientación.
