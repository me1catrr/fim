# Especificación común del colector docente

Fase 0 · 2026-11-27 · Estado: `borrador-ia`, pendiente de revisión
científica y docente. Documento **previo a cualquier capítulo** (también a
F04, que será el primero en desarrollarse). Define la geometría, los ejes, las
unidades, los convenios de signos, los materiales, las hipótesis, los apoyos,
las cargas y la evolución de los modelos E00–E05, de modo que ejemplos,
figuras, interactivos y código no tengan que rehacerse.

> **Aviso fijo.** Secuencia de modelos docentes idealizados, **inspirados** en
> los colectores cilindroparabólicos de la planta termosolar La Africana. No es
> un cálculo industrial certificado ni reproduce planos constructivos no
> disponibles. No se atribuyen a la instalación real dimensiones o
> propiedades no documentadas.

## 1. Clases de dato (ADR-007)

Cada valor de este documento lleva una clase:

| Abrev. | Clase |
|:--|:--|
| DOC-LA | Documentado · La Africana |
| DOC-OP | Documentado · otras plantas o colectores |
| NOR | Valor normativo o de referencia publicado (norma, atmósfera estándar) |
| MED | Medido experimentalmente (conjunto de datos D-xx) |
| NUM | Resultado numérico de un modelo identificado |
| IDE | Geometría idealizada |
| SIN | Parámetro sintético |
| HIP | Hipótesis docente |

Las fuentes y su estado de verificación están en
[fuentes-historia-datos.md](fuentes-historia-datos.md). Mientras un valor
DOC no esté verificado, se usa como **SIN** con el mismo orden de magnitud.

## 2. Unidades

- SI coherente en todo el código y en los ficheros de datos: **N, m, Pa, kg,
  s, rad**. Los resultados se presentan, cuando ayude a la lectura, en kN, mm,
  MPa y grados, indicando la conversión.
- Ángulos internos en radianes; en el texto y en los controles interactivos,
  en grados.
- Ninguna función del motor recibe magnitudes en unidades mezcladas.

## 3. Sistemas de referencia y convenios de signos

### 3.1 Ejes globales

Triedro dextrógiro ligado al terreno (HIP; ADR-010 y ADR-012, decisión del
profesor del 2026-11-28):

- **x**: eje longitudinal del colector: eje de seguimiento, paralelo al tubo
  receptor. En la sección apunta hacia el lector.
- **y**: vertical, positivo hacia arriba (opuesto a la gravedad).
- **z**: horizontal en la sección, hacia la izquierda del dibujo, de modo que
  (x, y, z) sea dextrógiro.

Los modelos planos (E02–E05) se formulan en el **plano transversal y–z**
(sección del colector). La gravedad es **g = (0, −g, 0)**.

**Tres sistemas de referencia** (ADR-012):

| Sistema | Ejes | Uso |
|:--|:--|:--|
| Global físico | (x, y, z) | Geometría tridimensional, datos y resultados que se comunican |
| Computacional 2D | X₂D = −z, Y₂D = y; giro positivo alrededor de +x (antihorario en el dibujo) | Cálculo matricial de los modelos planos (`FIM.jl`) |
| Local de barra | x̄ de i a j, ȳ = x̄ girado +90° en el plano X₂D–Y₂D | Matriz elemental y esfuerzos (ADR-010) |

Correspondencia de grados de libertad:

- u_X = −u_z;
- u_Y = u_y;
- φ = θ_x.

La gravedad en 2D es (0, −g).

### 3.2 Ejes propios del colector y ángulo de seguimiento

- Ejes (ξ, η) solidarios con la parábola: origen en el vértice, η según el
  eje óptico (hacia el foco), ξ en la sección transversal.
- **Eje de seguimiento:** recta paralela a x que pasa por el punto O_g del eje
  óptico situado a una distancia e_g del vértice (e_g > 0 hacia el foco).
  **El origen de los ejes globales se sitúa en el eje de seguimiento**; su
  altura sobre el terreno, H_g, es un parámetro aparte (HIP).
- **Ángulo de seguimiento θ:** giro del conjunto giratorio (reflector,
  brazos, estructura central) alrededor del eje de seguimiento, positivo
  según la regla de la mano derecha alrededor de +x (antihorario en el dibujo
  de la sección). θ = 0: apertura al cénit (eje óptico
  vertical). Rango de estudio y posición de abrigo: HIP, a fijar con fuentes
  (§11).
- **Cinemática del giro.** Un punto de coordenadas propias p = (ξ, η), con ξ
  según +X₂D (−z) y η según el eje óptico, ocupa en el sistema computacional
  2D la posición

  r(θ) = (X, Y) = R(θ) · (p − (0, e_g)),  con R(θ) = [[cos θ, −sen θ], [sen θ, cos θ]],

  y en globales (y, z) = (Y, −X). Se ha comprobado numéricamente que girar θ
  alrededor de +x equivale a girar θ antihorario en el plano X₂D–Y₂D
  (ADR-012). Por ejemplo, el foco está en r_F = (−(f − e_g) sen θ, (f − e_g)
  cos θ): con θ > 0 el eje óptico se inclina hacia −X₂D, es decir, hacia +z.
- **Eje de giro y centro de gravedad** (decisión del profesor del
  2026-11-28, que sustituye a la hipótesis anterior e_g = η_G).
  - **El eje de seguimiento coincide con el eje del tubo de torsión**, detrás
    del vértice del reflector (e_g < 0, HIP). **Valor base: e_g = −0,30 m**
    (HIP, elección docente; decisión del profesor del 2026-11-29, a propuesta
    de N3). Justificación:
    - con dos espejos por lado (n_e = 2), el brazo exterior mide 2,37 m y se
      inclina 24,5°, cerca del brazo docente de ADR-012 (2,8 m a 25°) que
      usan B-22, B-25 y E02; con e_g = −0,325 m serían 25° exactos;
    - es compatible con un tubo de radio exterior R_t = 0,20 m (**SIN**, solo
      para comprobar que el tubo no corta el reflector: holgura de 0,10 m);
    - es el valor que ya usan los tests de N3.

    **No hay datos de La Africana** para la posición ni el radio del tubo.
    Sensibilidad (útil para E05): con e_g = −0,50 m, brazo exterior de
    2,46 m a 28,7°; con −0,80 m, 2,62 m a 34,5°. Con un solo espejo por lado
    (n_e = 1), el modelo concentrado desplaza η_G unos 0,13 m, del orden de
    |e_g|: en E04 conviene n_e ≥ 2 o declarar esa aproximación. Ya no se impone e_g = η_G: con el tubo en el eje y detrás del
    vértice, todas las demás masas (reflector, receptor, brazos) quedan por
    encima del eje, y el par gravitatorio no puede anularse para todo θ sean
    cuales sean las masas.
  - **El centro de gravedad (ξ_G, η_G)** del conjunto giratorio se calcula
    en **F02** (tareas 3 y 4 de E00, véase §9) a partir de masas, secciones y
    posiciones justificadas (N3). No se inventan masas.
  - **Par gravitatorio respecto de +x** (caso general, producto vectorial en
    el sistema 2D): M_g(θ) = X_G(θ)·(−m g) = −m g X_G(θ), con r_G(θ) =
    R(θ)·((ξ_G, η_G) − (0, e_g)). Con G sobre el eje óptico (ξ_G = 0) y
    d = η_G − e_g > 0:

    M_g(θ) = m g d sen θ  (positivo antihorario, ADR-012), |M_g| = m g |d sen θ|.

    Es nulo en θ = 0 (apertura al cénit) y cambia de signo con θ. Con G entre
    el eje y el foco (d > 0), M_g tiene el mismo sentido que θ: el par es
    **desestabilizador** y θ = 0 es un equilibrio **inestable**, como en un
    péndulo invertido. Lo equilibra el accionamiento; la estructura necesita
    par en cualquier orientación distinta de θ = 0, sin cambiar su masa ni
    su geometría.
  - **Tres magnitudes distintas:** el momento gravitatorio M_g (acción
    exterior), la rigidez elástica de giro k_φ (relación entre el giro
    relativo y el momento resistente del apoyo en el modelo elástico, §7) y
    el par del accionamiento M_acc (lo que el motor aporta para mantener o
    cambiar la orientación). En equilibrio estático, la suma de momentos
    respecto del eje, incluidas otras cargas, es nula. **No se supone que
    k_φ compense el peso**: en el modelo elástico, la parte de M_g que no
    equilibra el accionamiento produce un giro φ = M/k_φ (error de
    seguimiento).
  - Consecuencia estática: el par máximo vale m g d, de modo que acercar el
    eje a G lo reduce. Que los diseños reales sitúen el eje con ese criterio
    es una afirmación pendiente de fuente. Una rotación alrededor
    del vértice (e_g = 0) solo vale como ilustración geométrica.

### 3.3 Ejes locales de barra y signos

El convenio completo, con figura, relaciones entre acciones nodales y
esfuerzos internos y correspondencia con CALFEM, está en
[convenio-signos.md](convenio-signos.md) (ADR-010, **aceptada el
2026-11-28**). Resumen:

- Eje local x̄ del nodo i al j; ȳ = x̄ girado 90° antihorario.
- Desplazamientos, giros, fuerzas y momentos nodales: positivos según los
  ejes (globales o locales, según el contexto); giro antihorario positivo.
- Esfuerzos internos: N positivo a tracción; M positivo si tracciona la fibra
  ȳ < 0; V positivo según +ȳ en la cara de normal +x̄, con dM/dx̄ = −V
  (decisión del profesor, 2026-11-28). Coincide con CALFEM en N, V y M.
- Ejes de dibujo (2026-11-28): y hacia arriba y z hacia la izquierda en la
  sección, con x hacia el lector. La estructura transversal se modela en el
  plano y–z, con x como eje de seguimiento (ADR-012).
- Grados de libertad por nodo en el sistema computacional 2D: barra
  articulada (u_X, u_Y); viga-pórtico (u_X, u_Y, φ), con φ = θ_x. Numeración
  global nodo a nodo, en este orden, base 1.
- **El signo de M depende del sentido i→j del elemento,** porque al
  invertirlo se invierte ȳ; N y V no cambian. En los diagramas, M se dibuja
  del lado de la fibra traccionada, que no depende del sentido (ADR-012). Por
  convenio, los brazos se orientan alejándose del eje de seguimiento.

### 3.4 Componentes estructurales (terminología común)

| Componente | Descripción en el modelo docente | Papel mecánico (HIP) |
|:--|:--|:--|
| Reflector (facetas de espejo) | Superficie parabólica de vidrio | Aporta masa y superficie expuesta al viento; **no aporta rigidez** |
| Apoyos de espejo | Puntos de unión faceta–brazo | Transmiten cargas puntuales; en ellos se miden los giros para la precisión óptica (§9) |
| Brazo | Elemento en voladizo desde la estructura central hasta los apoyos de espejo | Viga a flexión y axil (E02, E03) |
| Tirante | Refuerzo articulado del brazo | Barra a axil (E03) |
| Estructura transversal (costilla) | Brazos de ambos lados unidos a la estructura central en una misma sección | Pórtico o celosía plana (E04, E05) |
| Estructura central | Tubo o cajón de torsión longitudinal (SENERtrough: tubo de torsión) | En el plano: nudo central; su rigidez a torsión se modela con un muelle de giro k_φ (§7) |
| Pilonos y accionamiento | Soportes de la estructura central; un pilono lleva el accionamiento | Restringen traslaciones; el giro queda bloqueado en el accionamiento |
| Uniones | Brazo–estructura central: rígida; brazo–tirante y tirante–anclaje: articuladas; faceta–brazo: puntual articulada | Uniones semirrígidas: ampliación |

## 4. Geometría paramétrica (E00)

### 4.1 Parábola

En ejes propios: η = ξ² / (4f), con ξ ∈ [−W/2, W/2].

Una magnitud **derivada** por una relación exacta de otros datos no es una
clase nueva de ADR-007: hereda la clase de los datos de los que procede, y se
indica «derivada de…».

| Parámetro | Símbolo | Valor de referencia | Clase y fuente |
|:--|:--|:--|:--|
| Apertura | W | 5,76 m | DOC-OP: LS-3 y EuroTrough ET150 (G-02, G-03). Price et al. (2002) dan 5,76 m; otra fuente da 5,77 m (discrepancia de 1 cm) |
| Distancia focal | f | 1,71 m | DOC-OP: LS-3 y EuroTrough ET150 (G-02, G-03) |
| Ángulo de borde | φ_r | tan(φ_r / 2) = W / (4f) → ≈ 80,2° | Derivada exacta de W y f: hereda su clase (DOC-OP) |
| Profundidad de la parábola | h_p | h_p = W² / (16 f) → ≈ 1,21 m | Derivada exacta de W y f: hereda su clase (DOC-OP). Se escribe h_p para no confundirla con el canto h de una sección |
| Posición del receptor | — | foco (ξ, η) = (0, f) | Derivada exacta de f: hereda su clase (DOC-OP) |
| Longitud de módulo | L_m | 12 m | DOC-OP: LS-3 y EuroTrough (G-02, G-03) |
| Módulos por colector (SCA) | n_m | 12 | **DOC-LA**: La Africana, 12 módulos por SCA de 150 m (T-10). La longitud de módulo de La Africana (≈ 12,5 m = 150/12) es una inferencia, no un dato publicado |
| Tipología estructural de referencia | — | Tubo de torsión con brazos de chapa estampada (SENERtrough) | **DOC-LA** (fuente secundaria, T-07, G-05). Sus cotas no son públicas |
| Separación entre costillas (brazos) | s_c | — | HIP |
| Posición del eje de giro respecto al vértice | e_g | −0,30 m (eje del tubo de torsión, detrás del vértice) | HIP (decisión del 2026-11-28; valor base del 2026-11-29, propuesta de N3) |

**No documentado para La Africana** (no se ha encontrado fuente pública):
apertura, focal, ángulo de borde, secciones y materiales del tubo de torsión,
brazos y pilonos, altura del eje, cimentaciones, velocidad de abrigo, cargas de
diseño y frecuencias propias. Por eso **el colector docente usa la geometría
verificada de LS-3/EuroTrough (DOC-OP)** con la tipología de tubo de torsión y
brazos de SENERtrough, y se presenta como «inspirado en» La Africana, sin
atribuirle ningún dimensionado.

### 4.2 Discretización inicial

- Nudos de la costilla transversal: puntos de apoyo de los espejos sobre la
  parábola (n_e por semiapertura, HIP), unión con la estructura de torsión y
  apoyo en el pilar.
- Tabla de nudos (coordenadas en m) y tabla de conectividad (base 1, sin
  columna de número de elemento, como CALFEM Python) generadas por una única
  función Julia (`geometria_colector` → `nudos`, `topologia`).
- E00 produce la geometría; los modelos posteriores **la leen**, no la
  redefinen.

## 5. Material y secciones (E01)

| Propiedad | Valor | Clase | Nota |
|:--|:--|:--|:--|
| Material estructural | Acero estructural (S275 o S355) | HIP | SENERtrough usa acero al carbono (fuente secundaria, G-05); la calidad concreta no es pública |
| Módulo de elasticidad E | 210 GPa | NOR | CTE DB SE-A, apartado 4.2 (D-07); vigencia frente al Código Estructural pendiente |
| Coeficiente de Poisson ν | 0,3 | NOR | Ídem |
| Módulo de cortante G | 81 GPa (≈ E / (2(1 + ν))) | NOR | Ídem |
| Densidad ρ | 7850 kg/m³ | NOR | Ídem |
| Coeficiente de dilatación α | 1,2·10⁻⁵ K⁻¹ | NOR | Ídem; solo itinerario C (efectos térmicos) |
| Límite elástico f_y | S275: 275 MPa (t ≤ 16 mm); S355: 355 MPa (t ≤ 16 mm) | NOR | Ídem; disminuye con el espesor |
| Masa superficial de los espejos | m_e (kg/m²) | SIN | Pendiente de fuente (vidrio + soporte) |

Secciones (HIP): brazo y costilla con perfiles tubulares o abiertos. Los
perfiles son una **hipótesis de diseño o de estudio paramétrico**, no la
sección real del colector. Decisión del profesor del 2026-11-28 («solo
dimensiones»):

- de cada perfil solo se toman las **dimensiones nominales** con fuente
  registrada (NOR; para los IPE, h, b, t_w, t_f y r, ficha D-09);
- A, I, W, masa lineal e I_t las **calcula FIM.jl** (NUM), con dos modelos
  declarados: tres rectángulos y sección con acuerdos;
- las propiedades del catálogo comercial solo sirven de **contraste local**:
  no se versionan ni se publican, y no se exige coincidencia exacta (I_t por
  suma de rectángulos es una cota inferior). La estructura de torsión central se idealiza en el plano como
**nudo rígido** o como barra de gran rigidez (HIP declarada).

## 6. Hipótesis de cálculo (comunes a todos los modelos)

1. Pequeños desplazamientos y pequeñas deformaciones; régimen elástico
   lineal; material homogéneo e isótropo.
2. Análisis estático; las cargas de viento se tratan como estáticas
   equivalentes (la respuesta dinámica queda fuera; ver `resonancia`).
3. Modelos planos en el plano transversal y–z, calculados en el sistema
   computacional 2D (X₂D = −z, Y₂D = y; ADR-012) (E02–E05). El comportamiento
   longitudinal y la torsión del tubo central son ampliación.
4. Euler–Bernoulli en vigas (Timoshenko como ampliación); barras de celosía
   articuladas cuando se indique.
5. Uniones: rígidas o articuladas según el modelo, siempre declaradas.
6. Sin inestabilidad en el núcleo (pandeo y estabilidad: itinerario C).
7. Los espejos transmiten cargas a la costilla, pero no aportan rigidez
   (HIP).

## 7. Apoyos y condiciones de contorno

| Modelo | Apoyo | Tipo | Clase |
|:--|:--|:--|:--|
| E02 brazo aislado | Unión con la estructura de torsión | Empotramiento | HIP |
| E03 brazo reforzado | Unión con la estructura de torsión + tirante articulado anclado a un punto fijo | Empotramiento + articulación | HIP |
| E04 estructura transversal | Nudo central en el eje de seguimiento | u_y = u_z = 0 (u_X = u_Y = 0 en 2D); giro θ_x (φ en 2D) restringido por un muelle k_φ que representa la rigidez a torsión de la estructura central hasta el accionamiento (k_φ ≈ GJ/ℓ, HIP; J se da como dato de sección, sin desarrollar la teoría de torsión, por decisión del profesor del 2026-11-28). Caso base: sección del accionamiento, k_φ → ∞ (giro impedido) | HIP |
| E05 modelo integrador | Igual que E04, con k_φ finito y estudio de sensibilidad | Igual que E04 | HIP |

Antes de resolver, cada modelo comprueba que no hay mecanismos (rango de la
matriz reducida) y que las reacciones equilibran las cargas.

**Caso límite docente:** con k_φ = 0 la estructura transversal es un
mecanismo de giro alrededor del eje. La matriz reducida es singular y
`resolver` debe detectarlo y explicarlo antes de intentar la resolución. Con
cargas simétricas (θ = 0, M_g = 0) el sistema sigue siendo singular: la carga no
activa el mecanismo, pero la matriz no puede factorizarse. Es una buena
ocasión para distinguir mecanismo y carga compatible.

## 8. Cargas

| Caso | Expresión | Clase | Modelos |
|:--|:--|:--|:--|
| Peso propio | ρ g A por unidad de longitud de barra | NOR + HIP | E02–E05 |
| Peso de los espejos | P_k = m_e g b_k s_c (masa superficial × gravedad × ancho tributario × separación entre costillas); b_k es el ancho de espejo que corresponde al nudo k, medido **a lo largo del reflector (longitud de arco de la parábola)** y no en planta, porque m_e es masa por unidad de superficie de espejo. Se aplica en los nudos de apoyo de los espejos; en N por costilla | SIN | E02–E05 |
| Orientación | Componentes de la gravedad en ejes propios (ξ, η): (−g sen θ, −g cos θ), con e_ξ = (cos θ, sen θ) y e_η = (−sen θ, cos θ) en el sistema computacional 2D (X₂D, Y₂D) | derivado | E02–E05 |
| Viento idealizado | Dirección horizontal en la sección (±z en globales, ∓X₂D en 2D); los coeficientes dependen del ángulo relativo entre viento y apertura, que se obtiene de θ. q = ½ ρ_a v²; fuerzas y momentos mediante coeficientes adimensionales de ensayos en túnel (Hosoya et al., 2008, D-04). Contraste de órdenes de magnitud con las medidas de Nevada Solar One (D-01, D-02; colector distinto, W = 5 m). Referencia normativa de presión dinámica: CTE DB SE-AE (D-08; densidad del aire 1,25 kg/m³; zona de Posadas pendiente) | DOC-OP + MED + NOR + HIP | E05 (E04 opcional) |
| Temperatura | ΔT uniforme en barras | HIP | Itinerario C |

No se emplean combinaciones normativas: los casos son docentes. Cuando se use
un coeficiente aerodinámico, se indicará su fuente (D-xx), el rango de
validez y la orientación a la que corresponde.

## 9. Rigidez y precisión óptica

La deformación de la estructura modifica la pendiente local de los espejos;
un error de pendiente δ desvía el rayo reflejado aproximadamente 2δ. En E05 se
relacionarán los giros calculados en los apoyos de los espejos con la
desviación angular y con la posibilidad de que el rayo no alcance el tubo
receptor. Los umbrales cuantitativos (errores de pendiente admisibles,
diámetro del receptor) solo se usarán con fuente verificada; si no la hay, se
presentarán como HIP.

## 10. Evolución de los modelos y herencia

| Modelo | Capítulo | Estructura | Hereda de | Funciones Julia previstas (nombres del estudio de CALFEM) | Benchmarks |
|:--|:--|:--|:--|:--|:--|
| E00 | F00 (simbólico) y F02 (tareas 3 y 4) | En F00: geometría, ejes, nudos, conectividad y parámetros en forma simbólica, con clases de dato. En F02: secciones, masas, centroide frente a centro de masas, centro de gravedad del conjunto giratorio, elección de e_g y peso propio | — | `geometria_colector`, `numerar_gdl` | — |
| E01 | F01 | Material; estado tensional en un punto crítico | E00 | `matriz_constitutiva`, utilidades de tensores | B-01, B-02 |
| E02 | F02 | Brazo aislado en voladizo (peso propio + espejos, orientación), con las tareas 3 y 4 de E00 como datos de entrada | E00, E01 | Funciones analíticas de flecha y giro; energía | B-08, B-09 |
| E03 | F03 | Brazo reforzado con tirante (hiperestático de grado 1) | E02 | Flexibilidad; comparación con E02 ([derivación B-13](derivaciones/b13-brazo-tirante.md)) | B-11, B-13 |
| E04 | F04 | Estructura transversal completa (pórtico o celosía plana) | E00–E03 | `rigidez_barra2d`, `rigidez_viga2d`, `ensamblar!`, `resolver`, `extraer_desplazamientos`, `esfuerzos_viga2d` | B-04…B-07, B-13…B-16, B-19 |
| E05 | F05 | Modelo integrador: discretización, análisis paramétrico (θ, viento), verificación, precisión óptica | E00–E04 | Funciones de forma, matrices elementales por integración, convergencia | B-17, B-18, B-20 |

Reglas de continuidad:

- Un único fichero de parámetros (previsto: `data/colector/parametros.toml`,
  Fase 2), con la clase de cada valor; todo modelo lo lee.
- E03 debe reproducir E02 cuando la rigidez del tirante tiende a cero; E04
  debe reproducir E02/E03 en el subconjunto equivalente; E05 debe converger a
  E04 al refinar. Estas igualdades son tests.
- Figuras e interactivos leen los mismos datos de referencia (ADR-002).

## 11. Pendiente

1. Cotas oficiales de SENERtrough (apertura y focal) en la ficha técnica de
   Sener; si se publican, decidir si sustituyen a las de LS-3/EuroTrough.
2. Masa superficial de espejos con fuente. Secciones: dimensiones IPE
   registradas (D-09; falta comprobar que EN 10365:2026 no las cambia);
   perfiles tubulares, pendientes de fuente.
3. Selección de coeficientes aerodinámicos concretos de D-04 (casos, ángulos)
   y zona eólica de Posadas en el CTE (D-08).
4. Rango de θ y posición de abrigo (el colector de Nevada Solar One se pone
   en defensa 30° por debajo del horizonte; no extrapolar a SENERtrough).
5. Aprobación del convenio de signos de esfuerzos (§3.3, ADR-010).
6. Valor de k_φ (§7). (El valor base de e_g se fijó el 2026-11-29: −0,30 m,
   HIP, §3.2.)
7. Revisión científica y aprobación docente del profesor.
