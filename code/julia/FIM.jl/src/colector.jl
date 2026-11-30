# Colector cilindroparabólico docente (N3): centroides y centro de gravedad,
# longitud de arco de la parábola y geometría de la costilla transversal
# (especificación del colector §3.2, §4 y §5; ADR-012).
#
# Ejes propios (ξ, η) solidarios con la parábola: origen en el vértice, η
# según el eje óptico (hacia el foco), ξ según +X₂D cuando θ = 0. El origen de
# los ejes globales está en el eje de seguimiento O_g = (0, e_g) en propios, y
# un punto p ocupa en el sistema 2D la posición r(θ) = R(θ)(p − (0, e_g)).

"""
    centroide_geometrico(partes) -> (medida_total, xi_G, eta_G)

Centroide geométrico de un conjunto de partes `(medida, xi, eta)`: la
media de las posiciones (ξ, η) de sus centroides ponderada por su medida
geométrica (longitud, área o volumen, todas de la misma dimensión). No
depende de los materiales.
"""
centroide_geometrico(partes) = _media_ponderada(partes, :medida)

"""
    centro_gravedad(componentes) -> (m_total, xi_G, eta_G)

Centro de masas (de gravedad, con g uniforme) de un conjunto de componentes
`(m, xi, eta)`: masa m [kg] y posición (ξ, η) [m] del centro de masas de
cada uno. Es la media ponderada por las **masas**; coincide con el
centroide geométrico solo si la masa por unidad de medida es la misma en
todas las partes.

El eje de seguimiento **no** pasa por el centro de gravedad: coincide con
el eje del tubo de torsión, detrás del vértice (e_g < 0, HIP; decisión del
profesor del 2026-11-28, especificación §3.2). Con (ξ_G, η_G), el momento
gravitatorio respecto del eje lo da [`par_gravitatorio`](@ref).

Clase de dato: el resultado es NUM (resultado numérico) y hereda la clase
más débil de sus entradas (por ejemplo, SIN si alguna masa es sintética,
como m_e). La función no la asigna: la declara quien la usa.
"""
centro_gravedad(componentes) = _media_ponderada(componentes, :m)

"""
    par_gravitatorio(theta; m, eta_G, e_g, xi_G = 0.0, g = 9.81) -> M_g

Momento [N·m] del peso del conjunto giratorio (masa `m` [kg], centro de
gravedad (ξ_G, η_G) en ejes propios [m]) respecto del eje de seguimiento,
situado en (0, e_g), para el ángulo de seguimiento θ [rad]. Positivo
antihorario, alrededor de +x (ADR-012):

    M_g(θ) = −m g X_G(θ),   X_G(θ) = ξ_G cos θ − (η_G − e_g) sen θ,

y, con G sobre el eje óptico (ξ_G = 0) y d = η_G − e_g,
M_g(θ) = m g d sen θ (especificación §3.2). Con d > 0 (G por encima del
eje, entre el eje y el foco, como con e_g < 0) el par tiene el signo de θ:
es **desestabilizador**, como un péndulo invertido, y lo equilibra el
accionamiento. Es una acción exterior sobre el
conjunto giratorio; no es la rigidez k_φ del modelo ni el par del
accionamiento, que la equilibra junto con el resto de cargas.

g = 9,81 m/s² por defecto: HIP (valor redondeado; la gravedad normal es
9,80665 m/s²).
"""
function par_gravitatorio(theta; m, eta_G, e_g, xi_G = 0.0, g = 9.81)
    vals = Float64.((theta, eta_G, e_g, xi_G))
    all(isfinite, vals) || throw(ArgumentError("theta, eta_G, e_g y xi_G deben ser finitos"))
    m = _positivo("m", m); g = _positivo("g", g)
    θ, ηG, eg, ξG = vals
    return -m * g * (ξG * cos(θ) - (ηG - eg) * sin(θ))
end

function _media_ponderada(partes, campo)
    isempty(partes) && throw(ArgumentError("se necesita al menos una parte"))
    w = Float64[]; xs = Float64[]; ys = Float64[]
    for p in partes
        v = Float64(getfield(p, campo))
        (isfinite(v) && v >= 0) || throw(ArgumentError("$campo debe ser finito y no negativo (recibido: $v)"))
        (isfinite(p.xi) && isfinite(p.eta)) || throw(ArgumentError("posiciones no finitas: ($(p.xi), $(p.eta))"))
        push!(w, v); push!(xs, p.xi); push!(ys, p.eta)
    end
    total = sum(w)
    total > 0 || throw(ArgumentError("la suma de $campo debe ser positiva"))
    return (total, sum(w .* xs) / total, sum(w .* ys) / total)
end

"""
    longitud_arco_parabola(xi, f) -> s

Longitud de arco [m] de la parábola η = ξ²/(4f) entre el vértice y la
abscisa ξ (con signo):

    s(ξ) = (ξ/2)·√(1 + (ξ/2f)²) + f·asinh(ξ/(2f)).
"""
function longitud_arco_parabola(xi, f)
    f = _positivo("f", f)
    t = Float64(xi) / (2f)
    return f * (t * sqrt(1 + t^2) + asinh(t))
end

"""
    geometria_colector(; W = 5.76, f = 1.71, e_g, n_e, theta = 0.0, topologia = :radial) -> NamedTuple

Geometría de la costilla transversal del colector docente (especificación
§4), única fuente de nudos y conectividad para E00–E05.

Parámetros y clases de dato (ADR-007):

- `W` apertura y `f` distancia focal [m]: DOC-OP (LS-3/EuroTrough, G-02,
  G-03) **solo** con los valores de referencia 5,76 m y 1,71 m; con otros
  valores (estudio paramétrico) se etiquetan SIN. Ángulo de borde
  φ_r = 2 atan(W/(4f)) y profundidad h_p = W²/(16f): derivadas exactas,
  heredan la clase de W y f;
- `e_g` [m]: posición del eje de seguimiento sobre el eje óptico, medida
  desde el vértice (> 0 hacia el foco). Caso base: el eje del tubo de
  torsión, detrás del vértice (e_g < 0), HIP (§3.2, decisión del
  2026-11-28; ya no se impone e_g = η_G). e_g = 0 solo vale como
  ilustración geométrica;
- `n_e`: apoyos de espejo por semiapertura, HIP. El apoyo k está en el
  centro de su franja de reflector, ξ_k = (k − ½)·W/(2n_e), sobre la
  parábola (HIP);
- `theta` [rad]: ángulo de seguimiento, positivo alrededor de +x (§3.2),
  HIP;
- `topologia`: `:radial` (un brazo recto del eje a cada apoyo) o `:cadena`
  (brazo del eje al primer apoyo y tramos entre apoyos consecutivos), HIP.

Hipótesis del nudo central (HIP, especificación §5): el nudo 1 está en el
eje de seguimiento, que es el eje del tubo de torsión; la estructura de
torsión se idealiza como un nudo rígido en el que concurren los brazos (sin
su sección ni su excentricidad).

Cargas de los espejos, **modelo concentrado (HIP)**: el peso de cada franja
de reflector, P_k = m_e g b_k s_c (§8), se aplica en su apoyo (nudo k), que
no es su centro de masas. Para que η_G (F02) y el par de las cargas en E04
sean coherentes, η_G debe calcularse con esas mismas masas concentradas en
los apoyos; `centroides_franja` da el centroide exacto de cada franja (arco
de parábola) para cuantificar la aproximación. **Advertencia:** con n_e
pequeño el error es apreciable: el centro de gravedad de los espejos sube
Δη_G = Σ b_k (η̄_k − η_k) / Σ b_k respecto del modelo concentrado
(`delta_eta_G_espejos`; ≈ 0,13 m con n_e = 1), y esa diferencia entra en
M_g = m g (η_G − e_g) sen θ. Disminuye como 1/n_e².

Numeración (base 1): nudo 1 en el eje de seguimiento; nudos 2 … n_e + 1 los
apoyos del lado ξ > 0 (de dentro afuera) y n_e + 2 … 2n_e + 1 los del lado
ξ < 0. Cada elemento va del nudo más cercano al eje al más alejado (los
brazos se orientan alejándose del eje, ADR-012 §4).

Devuelve:

- `propias` (ξ, η), `nudos` (X₂D, Y₂D) para el ángulo θ y `fisicas` (y, z),
  matrices (2n_e + 1) × 2 en m;
- `topologia`: matriz de conectividad (n_elementos × 2, base 1, sin
  columna de número de elemento, como CALFEM Python);
- `arco_tributario`: ancho tributario b_k de cada nudo [m], medido como
  longitud de arco de reflector de su franja (0 en el eje); el peso de
  espejos en el apoyo k es P_k = m_e g b_k s_c (§8; m_e SIN, s_c HIP);
- `centroides_franja`: centroide (ξ̄, η̄) del arco de reflector de la
  franja de cada apoyo, en ejes propios [m] (filas alineadas con los nudos
  2 … 2n_e + 1), por integración exacta sobre la parábola (t = ξ/(2f)):
  ∫ξ ds = (4f²/3)(1 + t²)^(3/2) y
  ∫η ds = (f²/4)[t(2t² + 1)√(1 + t²) − asinh t];
- `delta_eta_franja` (η̄_k − η_k de cada apoyo, m) y
  `delta_eta_G_espejos` (Δη_G de los espejos, m; véase la advertencia);
- `foco` (X₂D, Y₂D) para el ángulo θ, `parametros` y `clases`.
"""
function geometria_colector(; W = 5.76, f = 1.71, e_g, n_e::Integer, theta = 0.0, topologia::Symbol = :radial)
    W = _positivo("W", W); f = _positivo("f", f)
    (isfinite(e_g)) || throw(ArgumentError("e_g debe ser finito (recibido: $e_g)"))
    n_e >= 1 || throw(ArgumentError("n_e debe ser al menos 1 (recibido: $n_e)"))
    isfinite(theta) || throw(ArgumentError("theta debe ser finito"))
    topologia in (:radial, :cadena) || throw(ArgumentError("topología desconocida: $topologia (válidas: :radial, :cadena)"))
    a = W / (2n_e)                                                     # anchura de franja en ξ
    xi_der = [(k - 0.5) * a for k in 1:n_e]
    xi = vcat(0.0, xi_der, -xi_der)
    eta = vcat(Float64(e_g), [x^2 / (4f) for x in xi[2:end]])          # nudo 1: eje de seguimiento
    propias = hcat(xi, eta)
    c, s = cos(theta), sin(theta)
    rot(p) = (c * p[1] - s * (p[2] - e_g), s * p[1] + c * (p[2] - e_g))
    nudos = reduce(vcat, [collect(rot(propias[k, :]))' for k in axes(propias, 1)])
    fisicas = reduce(vcat, [collect(coordenadas_fisicas(nudos[k, 1], nudos[k, 2]))' for k in axes(nudos, 1)])
    der = collect(2:n_e+1); izq = collect(n_e+2:2n_e+1)
    pares = Tuple{Int,Int}[]
    for lado in (der, izq)
        if topologia === :radial
            append!(pares, [(1, k) for k in lado])
        else
            push!(pares, (1, lado[1]))
            append!(pares, [(lado[k], lado[k+1]) for k in 1:n_e-1])
        end
    end
    topo = reduce(vcat, [[i j] for (i, j) in pares])
    arco = vcat(0.0, [longitud_arco_parabola(k * a, f) - longitud_arco_parabola((k - 1) * a, f) for k in 1:n_e])
    arco = vcat(arco, arco[2:end])
    # Centroides exactos de las franjas (lado ξ > 0; el otro, simétrico).
    Sxi(t) = 4f^2 / 3 * (1 + t^2)^1.5
    Seta(t) = f^2 / 4 * (t * (2t^2 + 1) * sqrt(1 + t^2) - asinh(t))
    cen = map(1:n_e) do k
        ta, tb = (k - 1) * a / (2f), k * a / (2f)
        ds = arco[k+1]
        ((Sxi(tb) - Sxi(ta)) / ds, (Seta(tb) - Seta(ta)) / ds)
    end
    centroides = vcat(reduce(vcat, [[x y] for (x, y) in cen]), reduce(vcat, [[-x y] for (x, y) in cen]))
    deta = centroides[:, 2] .- eta[2:end]
    deta_G = sum(arco[2:end] .* deta) / sum(arco[2:end])
    foco = rot((0.0, f))
    phi_r = 2atan(W / (4f)); h_p = W^2 / (16f)
    referencia = W == 5.76 && f == 1.71
    cW = W == 5.76 ? "DOC-OP" : "SIN"; cf = f == 1.71 ? "DOC-OP" : "SIN"
    cder = (referencia ? "DOC-OP" : "SIN") * " (derivada de W y f)"
    return (propias = propias, nudos = nudos, fisicas = fisicas, topologia = topo, arco_tributario = arco,
            centroides_franja = centroides, delta_eta_franja = deta, delta_eta_G_espejos = deta_G, foco = foco,
            parametros = (W = W, f = f, phi_r = phi_r, h_p = h_p, e_g = Float64(e_g), n_e = Int(n_e),
                          theta = Float64(theta), topologia = topologia),
            clases = (W = cW, f = cf, phi_r = cder, h_p = cder, e_g = "HIP", n_e = "HIP",
                      posicion_apoyos = "HIP", theta = "HIP", topologia = "HIP",
                      nudo_central = "HIP (nudo rígido en el eje del tubo de torsión)",
                      cargas_espejos = "HIP (modelo concentrado en los apoyos)"))
end
