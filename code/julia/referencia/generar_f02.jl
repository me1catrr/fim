# Genera data/referencia/f02.json: ÚNICA fuente de las cifras del capítulo F02
# (shortcode `num`, ejercicios con `fuente=`) y patrón con el que se contrasta
# el módulo JS assets/js/f02-energia.js (assets/js/f02-energia.test.js). ADR-002.
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_f02.jl
#
# No se edita a mano. Si alguna comprobación falla, el script se detiene y no
# escribe nada. La CI lo vuelve a ejecutar y exige el mismo JSON
# (code/julia/FIM.jl/scripts/comprobar_referencias.jl).
#
# Estructura de la verificación (cada desplazamiento se obtiene por vías
# independientes y se exige que coincidan antes de escribir):
#   1. fórmula cerrada de la elástica (integración de EI v'' = M);
#   2. trabajo virtual con fuerza unidad, integrado con Gauss–Legendre de 3
#      puntos (exacto para los polinomios de grado ≤ 5 que aparecen);
#   3. Castigliano: derivada de U(P) por diferencias centradas (U es
#      cuadrática en P, así que la diferencia centrada es exacta salvo redondeo);
#   4. método directo de rigidez con FIM.jl (elementos de Hermite con cargas
#      nodales equivalentes: desplazamientos nodales exactos);
#   5. benchmarks ya verificados de FIM.jl (b08.json, b09.json, b10.json).
#
# Clases de dato (ADR-007): NOR normativo, DOC-OP documentado de otras plantas,
# SIN sintético, HIP hipótesis, NUM resultado numérico. Ejes: computacional 2D
# (X₂D = −z, Y₂D = y) y local de barra (ADR-012); signos de ADR-010.
#
# Dependencia declarada: E02 y las tareas 3 y 4 de E00 esperan a N3
# (geometria_colector, catálogo de perfiles D-xx, masas con fuente). Aquí NO
# hay masas, áreas ni perfiles del colector: el brazo es el sintético de
# ADR-012 §4 (B-22) y las masas del ejemplo de centro de gravedad son relativas
# y ficticias (SIN).

using LinearAlgebra
using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

const mm = 1e-3; const kN = 1e3; const mrad = 1e-3; const GPa = 1e9

cerca(a, b; rtol = 1e-10, atol = 0.0) = abs(a - b) <= atol + rtol * abs(b)

# Gauss–Legendre de 3 puntos en [a, b]: exacto hasta grado 5.
function gauss3(f, a, b)
    ξ = (-sqrt(3 / 5), 0.0, sqrt(3 / 5)); w = (5 / 9, 8 / 9, 5 / 9)
    c, h = (a + b) / 2, (b - a) / 2
    return h * sum(w[k] * f(c + h * ξ[k]) for k in 1:3)
end

# =====================================================================
# Material (especificación del colector §5) y gravedad
# =====================================================================
E = 210e9          # Pa      (NOR, CTE DB SE-A 4.2)
ν = 0.3            # —       (NOR)
ρ = 7850.0         # kg/m³   (NOR)
g = 9.81           # m/s²    (HIP: redondeo de la gravedad normal 9,80665)

# =====================================================================
# Problema común · voladizo con P en el extremo y q uniforme (SIN; datos de
# B-08 y B-09). Origen x = 0 en el empotramiento; P y q hacia abajo.
# =====================================================================
#region voladizo_metodos
L, I, A = 2.0, 4e-6, 2e-3          # m, m⁴, m²  (SIN)
P, q = 5.0e3, 1.0e4                # N, N/m     (SIN)
EI = E * I

# Esfuerzos (ADR-010): M(x) < 0 (tracciona la fibra superior)
M(x; P = P, q = q) = -P * (L - x) - q * (L - x)^2 / 2
m_unidad(x) = -(L - x)             # fuerza unidad hacia abajo en x = L

# 1. Elástica: superposición de las fórmulas cerradas
δ_P = P * L^3 / (3EI);  δ_q = q * L^4 / (8EI);  δ_elastica = δ_P + δ_q
θ_P = P * L^2 / (2EI);  θ_q = q * L^3 / (6EI)

# 2. Fuerza unidad: δ = ∫ M m / EI dx
δ_unidad = gauss3(x -> M(x) * m_unidad(x) / EI, 0, L)

# 3. Castigliano: δ = ∂U/∂P, con U = ∫ M² / (2EI) dx
U(P_) = gauss3(x -> M(x; P = P_)^2 / (2EI), 0, L)
h = 1e-3 * P
δ_castigliano = (U(P + h) - U(P - h)) / (2h)
#endregion

# Energía por partes: U = U_P + U_Pq + U_q
U_P  = P^2 * L^3 / (6EI)
U_q  = q^2 * L^5 / (40EI)
U_Pq = P * q * L^4 / (8EI)
U_total = U(P)

# 4. Rigidez (FIM.jl, F04): un elemento de Hermite basta para el extremo
#region voladizo_matricial
coord = [0.0 0.0; L 0.0]
gdl = numerar_gdl(2, 3)
ex, ey = coordenadas_elemento(coord, (1, 2))
K = zeros(6, 6); f = zeros(6)
ensamblar!(K, f, gdl_elemento(gdl, (1, 2)), rigidez_viga2d(ex, ey; E = E, A = A, I = I),
           cargas_nodales_equivalentes_viga2d(ex, ey; qy = -q))
f[gdl[2, 2]] += -P                         # P hacia abajo en el extremo
u, r = resolver(K, f, gdl[1, :])
δ_matricial = -u[gdl[2, 2]]                # flecha hacia abajo, positiva
θ_matricial = -u[gdl[2, 3]]                # giro horario, positivo
#endregion
κ_voladizo = diagnosticar_rigidez(K, gdl[1, :]).condicion

# Contraste con los benchmarks verificados (b08.json, b09.json)
b08 = leer_referencia(joinpath(RAIZ, "data", "referencia", "b08.json"))
b09 = leer_referencia(joinpath(RAIZ, "data", "referencia", "b09.json"))
@assert b08["datos"]["L"] == L && b08["datos"]["I"] == I && b08["datos"]["P"] == P
@assert b09["datos"]["L"] == L && b09["datos"]["I"] == I && b09["datos"]["w"] == q
@assert cerca(δ_P, b08["analitica"]["delta"])
@assert cerca(δ_q, -b09["analitica"]["v"][end])
for δ in (δ_unidad, δ_castigliano, δ_matricial)
    @assert cerca(δ, δ_elastica; rtol = 1e-9) "métodos discrepantes: $δ frente a $δ_elastica"
end
@assert cerca(θ_matricial, θ_P + θ_q; rtol = 1e-9)
@assert cerca(U_total, U_P + U_q + U_Pq; rtol = 1e-12)
@assert cerca(U_P, P * δ_P / 2)            # Clapeyron con una sola carga
@assert cerca(r[gdl[1, 2]], P + q * L; rtol = 1e-9)        # reacción vertical
@assert cerca(r[gdl[1, 3]], P * L + q * L^2 / 2; rtol = 1e-9)  # momento de empotramiento (antihorario)

# Errores típicos que reconocen los diagnósticos «valor» (ADR-002):
δ_q_carga_en_extremo = q * L * L^3 / (3EI)  # q L concentrada en el extremo
δ_q_carga_en_centro  = (q * L) * (L / 2)^2 * (3L - L / 2) / (6EI)  # q L en L/2 (resultante)

# =====================================================================
# Viga biapoyada con q uniforme (SIN; datos de B-10)
# =====================================================================
#region biapoyada_unidad
Mb(x) = q * x * (L - x) / 2                     # > 0: tracciona la fibra inferior
mb(x) = x <= L / 2 ? x / 2 : (L - x) / 2        # fuerza unidad hacia abajo en L/2
δb_unidad = gauss3(x -> Mb(x) * mb(x) / EI, 0, L / 2) + gauss3(x -> Mb(x) * mb(x) / EI, L / 2, L)
#endregion
δb = 5q * L^4 / (384EI); Mb_max = q * L^2 / 8; θb = q * L^3 / (24EI)
b10 = leer_referencia(joinpath(RAIZ, "data", "referencia", "b10.json"))
@assert b10["datos"]["L"] == L && b10["datos"]["w"] == q
@assert cerca(δb_unidad, δb; rtol = 1e-12)
@assert cerca(δb, -minimum(b10["analitica"]["v"]))
δb_mitad_carga = 5q * L^4 / (768EI)             # error: integrar solo media viga

# =====================================================================
# Celosía simétrica de dos barras (SIN): apoyos articulados en (∓a, 0),
# vértice en (0, hc) con carga P_c hacia abajo; barras a αc sobre la horizontal
# =====================================================================
Lc, αc, Ac, Pc = 2.0, deg2rad(40.0), 3e-4, 1.0e4    # m, rad, m², N (SIN)
#region celosia_unidad
Nc = -Pc / (2 * sin(αc))            # axil de cada barra (compresión)
nc = -1 / (2 * sin(αc))             # axil con la fuerza unidad en el vértice
δc_unidad = 2 * Nc * nc * Lc / (E * Ac)
#endregion
a, hc = Lc * cos(αc), Lc * sin(αc)
coordc = [-a 0.0; a 0.0; 0.0 hc]
gdlc = numerar_gdl(3, 2)
Kc = zeros(6, 6); fc = zeros(6)
for nodos in ((1, 3), (2, 3))
    ensamblar!(Kc, gdl_elemento(gdlc, nodos), rigidez_barra2d(coordenadas_elemento(coordc, nodos)...; E = E, A = Ac))
end
fc[gdlc[3, 2]] = -Pc
prescritos_c = vcat(gdlc[1, :], gdlc[2, :])
uc, rc = resolver(Kc, fc, prescritos_c)
δc_matricial = -uc[gdlc[3, 2]]
Nc_matricial = esfuerzos_barra2d(coordenadas_elemento(coordc, (1, 3))..., uc[gdl_elemento(gdlc, (1, 3))]; E = E, A = Ac)
κ_celosia = diagnosticar_rigidez(Kc, prescritos_c).condicion
@assert cerca(δc_matricial, δc_unidad; rtol = 1e-9)
@assert cerca(Nc_matricial, Nc; rtol = 1e-9)
@assert cerca(δc_unidad, Pc * Lc / (2E * Ac * sin(αc)^2); rtol = 1e-12)
Uc = 2 * Nc^2 * Lc / (2E * Ac)
@assert cerca(Uc, Pc * δc_unidad / 2; rtol = 1e-12)
δc_sen_simple = Pc * Lc / (2E * Ac * sin(αc))   # error: sen α en lugar de sen² α

# =====================================================================
# Influencia del cortante (profundizar, Timoshenko): voladizo con P, sección
# rectangular b×h, κ = 5/6. δ_V/δ_M = 3EI/(κ G A L²) = E/(4κG)·(h/L)²
# =====================================================================
κs = 5 / 6
Gc = E / (2(1 + ν))
esbelteces = [3.0, 5.0, 10.0, 20.0]
cociente_cortante_pct = [100 * E / (4κs * Gc) / λ^2 for λ in esbelteces]

# =====================================================================
# Brazo sintético inclinado (ADR-012 §4, datos de B-22) con peso propio:
# ilustra E02 con parámetros SIN; NO es el brazo del colector.
# Brazo derecho: x̄ forma β = α + θ con +X₂D; izquierdo: β = π − α + θ.
# =====================================================================
#region brazo_e02
Lb, αb, Ab, Ib = 2.8, deg2rad(25.0), 4e-3, 2e-5    # m, rad, m², m⁴ (SIN)
Pk = [1200.0, 1200.0]; ak = [Lb / 2, Lb]           # pesos de espejo (SIN) y posiciones
qb = ρ * g * Ab                                    # peso propio por unidad de longitud

# Esfuerzos y flecha del voladizo inclinado: solo cuenta la componente de la
# gravedad normal a la barra (−cos β según ȳ) para la flexión, y la axial
# (−sen β según x̄) para N.
function brazo(β; L = Lb, EI = E * Ib, q = qb, P = Pk, a = ak)
    c, s = cos(β), sin(β)
    δ = c * (q * L^4 / (8EI) + sum(P[k] * a[k]^2 * (3L - a[k]) / (6EI) for k in eachindex(P)))
    φ = c * (q * L^3 / (6EI) + sum(P[k] * a[k]^2 / (2EI) for k in eachindex(P)))
    M0 = -c * (q * L^2 / 2 + sum(P[k] * a[k] for k in eachindex(P)))
    V0 = -c * (q * L + sum(P))
    N0 = -s * (q * L + sum(P))
    return (; delta = δ, phi = φ, M = M0, V = V0, N = N0)   # δ y φ: hacia −ȳ y horario positivos
end
#endregion

e_der = brazo(αb)                # θ = 0, brazo derecho
e_izq = brazo(π - αb)            # θ = 0, brazo izquierdo (simétrico)

# Contraste 1: solo pesos puntuales = B-22 (b22.json, verificado en FIM.jl)
b22 = brazo(αb; q = 0.0)
ref22 = leer_referencia(joinpath(RAIZ, "data", "referencia", "b22.json"))
@assert ref22["datos"]["L"] == Lb && ref22["datos"]["I"] == Ib && ref22["datos"]["P"] == Pk[1]
@assert cerca(ref22["datos"]["alpha"], αb; rtol = 1e-15)
@assert cerca(b22.delta, ref22["analitica"]["delta_normal_punta"]; rtol = 1e-12)
@assert cerca(b22.M, ref22["analitica"]["M_empotramiento"]; rtol = 1e-12)

# Contraste 2: método directo de rigidez con FIM.jl (4 elementos inclinados,
# peso propio proyectado en ejes locales y pesos en los nudos 3 y 5)
nb = 4
coordb = [s * Lb .* [cos(αb) sin(αb)] for s in range(0, 1; length = nb + 1)]
coordb = reduce(vcat, coordb)
gdlb = numerar_gdl(nb + 1, 3)
Kb = zeros(3(nb + 1), 3(nb + 1)); fb = zeros(3(nb + 1))
for e in 1:nb
    exb, eyb = coordenadas_elemento(coordb, (e, e + 1))
    ensamblar!(Kb, fb, gdl_elemento(gdlb, (e, e + 1)), rigidez_viga2d(exb, eyb; E = E, A = Ab, I = Ib),
               cargas_nodales_equivalentes_viga2d(exb, eyb; qx = -qb * sin(αb), qy = -qb * cos(αb)))
end
fb[gdlb[3, 2]] -= Pk[1]; fb[gdlb[nb+1, 2]] -= Pk[2]
ub, rb = resolver(Kb, fb, gdlb[1, :])
ȳb = [-sin(αb), cos(αb)]
δb_matricial = -dot(ub[gdlb[nb+1, 1:2]], ȳb)
κ_brazo = diagnosticar_rigidez(Kb, gdlb[1, :]).condicion
@assert cerca(δb_matricial, e_der.delta; rtol = 1e-9)
@assert cerca(-ub[gdlb[nb+1, 3]], e_der.phi; rtol = 1e-9)
@assert cerca(rb[gdlb[1, 3]], -e_der.M; rtol = 1e-9)   # reacción = −M de empotramiento (ADR-010)
@assert cerca(rb[gdlb[1, 2]], qb * Lb + sum(Pk); rtol = 1e-9)
@assert cerca(e_izq.delta, -e_der.delta) && cerca(e_izq.M, -e_der.M) && cerca(e_izq.N, e_der.N)

# Barrido en θ (para la tabla sin JavaScript y el contraste del JS)
θs_deg = collect(-60.0:15.0:60.0)
barrido = [(theta_deg = t,
            der = brazo(αb + deg2rad(t)), izq = brazo(π - αb + deg2rad(t))) for t in θs_deg]

# =====================================================================
# E00 · tareas 3 y 4: geometría del reflector (DOC-OP, LS-3/EuroTrough) y
# centroide frente a centro de masas
# =====================================================================
W, fo = 5.76, 1.71                     # m (DOC-OP, G-02/G-03)
#region e00_geometria
h_p = W^2 / (16fo)                     # profundidad de la parábola η(W/2)
φ_r = 2atan(W / (4fo))                 # ángulo de borde
ds(ξ) = sqrt(1 + (ξ / (2fo))^2)        # elemento de arco de η = ξ²/(4f)
# Longitud del arco y centroide de la línea (reflector de espesor uniforme)
s_arco = 2 * sum(gauss3(ds, a, a + W / 2 / 200) for a in range(0, W / 2; length = 201)[1:200])
η_arco = 2 * sum(gauss3(ξ -> ξ^2 / (4fo) * ds(ξ), a, a + W / 2 / 200) for a in range(0, W / 2; length = 201)[1:200]) / s_arco
# Centroide del segmento parabólico (superficie entre la parábola y la cuerda)
η_area = 3h_p / 5
#endregion
# Contraste: longitud de arco en forma cerrada
u_ = W / (4fo)
s_cerrada = 2fo * (u_ * sqrt(1 + u_^2) + asinh(u_))
@assert cerca(s_arco, s_cerrada; rtol = 1e-12)
# Contraste: centroide de la línea en forma cerrada. Con t = ξ/(2f):
# ∫η ds = 2·(2f²)·∫₀^u t²√(1+t²) dt, con ∫t²√(1+t²) dt = [t(2t²+1)√(1+t²) − arsinh t]/8
I2(t) = (t * (2t^2 + 1) * sqrt(1 + t^2) - asinh(t)) / 8
η_arco_cerrada = 2 * 2fo^2 * I2(u_) / s_cerrada
@assert cerca(η_arco, η_arco_cerrada; rtol = 1e-12)
@assert η_arco < h_p && η_arco > 0
@assert cerca(φ_r, 2atan(W / (4fo)))

# Ejemplo de centro de gravedad con masas RELATIVAS FICTICIAS (SIN). Posiciones:
# reflector en el centroide de su línea y receptor en el foco (derivadas de
# DOC-OP); tubo de torsión detrás del vértice, en η_t (HIP, ilustrativa, como en
# la figura de F00); brazos concentrados en el punto medio entre el tubo y la
# media profundidad del reflector (HIP). NO son masas del colector (N3).
# Eje de seguimiento = eje del tubo de torsión, e_g = η_t < 0 (especificación
# §3.2, decisión del profesor del 2026-11-28; ya no se impone e_g = η_G).
η_t = -0.30                            # m (HIP, posición ilustrativa del tubo)
e_g = η_t
#region cdg
componentes = [
    (nombre = "reflector", m = 1.00, eta = η_arco),
    (nombre = "receptor y soportes", m = 0.10, eta = fo),
    (nombre = "brazos", m = 0.40, eta = (η_t + h_p / 2) / 2),
    (nombre = "tubo de torsión", m = 0.80, eta = η_t),
]
centro(c) = (m = sum(x.m for x in c), eta = sum(x.m * x.eta for x in c) / sum(x.m for x in c))
G = centro(componentes)
# Par gravitatorio respecto de +x dividido por g (especificación §3.2):
# r_G(θ) = R(θ)·((ξ_G, η_G) − (0, e_g)) y M_g = −m g X_G(θ), es decir,
# M_g/g = m·[(η_G − e_g)·sen θ − ξ_G·cos θ]   (antihorario positivo, ADR-012)
function par_por_g(m, ξ_G, η_G, e_g, θ)
    X_G = cos(θ) * ξ_G - sin(θ) * (η_G - e_g)
    return -m * X_G
end
#endregion
# Contraste del producto vectorial con la fórmula de G sobre el eje óptico
@assert cerca(par_por_g(G.m, 0.0, G.eta, e_g, 0.7), G.m * (G.eta - e_g) * sin(0.7); rtol = 1e-14)
@assert par_por_g(G.m, 0.0, G.eta, e_g, 0.0) == 0.0                 # nulo en θ = 0
@assert par_por_g(G.m, 0.0, G.eta, e_g, 0.5) > 0 > par_por_g(G.m, 0.0, G.eta, e_g, -0.5)  # cambia de signo
# Una masa añadida en G no mueve G
G_masa_en_G = centro(vcat(componentes, [(nombre = "extra", m = 0.5, eta = G.eta)]))
@assert cerca(G_masa_en_G.eta, G.eta; rtol = 1e-14)
# El peso del tubo, en el eje, no produce par: duplicar su masa acerca G al
# eje, pero m (η_G − e_g) no cambia
doble = [c.nombre == "tubo de torsión" ? merge(c, (m = 2c.m,)) : c for c in componentes]
Gd = centro(doble)
@assert cerca(par_por_g(Gd.m, 0.0, Gd.eta, e_g, π / 2), par_por_g(G.m, 0.0, G.eta, e_g, π / 2); rtol = 1e-12)
@assert Gd.eta < G.eta
η_G_sin_tubo = centro(componentes[1:3]).eta
# Con el tubo en el eje y detrás del vértice, todas las demás masas quedan por
# encima del eje: G está siempre por encima (d = η_G − e_g > 0) y el par no
# puede anularse para todo θ (motivo de la decisión del profesor).
@assert all(c.eta > η_t for c in componentes[1:3]) && G.eta > e_g
# Barrido en θ para la tabla sin JavaScript y el contraste del JS; caso con G
# desplazado lateralmente (ξ_G sintético, SIN) para el caso general
ξ_lateral = 0.05                       # m (SIN)
θs_cdg = collect(-90.0:30.0:90.0)
par_barrido = [par_por_g(G.m, 0.0, G.eta, e_g, deg2rad(t)) for t in θs_cdg]
par_lateral = [par_por_g(G.m, ξ_lateral, G.eta, e_g, deg2rad(t)) for t in θs_cdg]
# Con G desplazado, el par se anula en tan θ = ξ_G/(η_G − e_g), no en θ = 0
θ_cero_lateral = atan(ξ_lateral / (G.eta - e_g))
@assert abs(par_por_g(G.m, ξ_lateral, G.eta, e_g, θ_cero_lateral)) <= 1e-15

# =====================================================================
documento = (
    capitulo = "F02",
    clases_de_dato = "ADR-007: NOR normativo, DOC-OP documentado de otras plantas, SIN sintético, HIP hipótesis docente, NUM resultado numérico",
    presentacion = "Claves sin sufijo en SI (N, m, Pa, J); sufijos de presentación: _mm, _kN, _kNm, _mrad, _GPa, _pct, _deg",
    dependencia = "E02 y las tareas 3 y 4 de E00 en forma simbólica hasta N3 (geometria_colector, catálogo de perfiles D-xx y masas con fuente). Ningún valor de este fichero es una masa, un área o un perfil del colector",
    material = (clase = "NOR (E, ν, ρ); HIP (g redondeado)", E_GPa = E / GPa, nu = ν, rho = ρ, g = g),
    voladizo = (
        clase = "SIN (datos de B-08 y B-09); resultados NUM",
        L = L, I = I, A = A, P_kN = P / kN, q_kN_m = q / kN, EI = EI,
        EI_kNm2 = EI / kN,
        delta_P_mm = δ_P / mm, delta_q_mm = δ_q / mm, delta_mm = δ_elastica / mm,
        theta_P_mrad = θ_P / mrad, theta_q_mrad = θ_q / mrad, theta_mrad = (θ_P + θ_q) / mrad,
        M_emp_kNm = M(0.0) / kN, V_emp_kN = -(P + q * L) / kN, R_kN = (P + q * L) / kN,
        U_P = U_P, U_q = U_q, U_Pq = U_Pq, U = U_total,
        delta_unidad_mm = δ_unidad / mm, delta_castigliano_mm = δ_castigliano / mm,
        delta_matricial_mm = δ_matricial / mm, theta_matricial_mrad = θ_matricial / mrad,
        dif_unidad_rel = abs(δ_unidad - δ_elastica) / δ_elastica,
        dif_castigliano_rel = abs(δ_castigliano - δ_elastica) / δ_elastica,
        dif_matricial_rel = abs(δ_matricial - δ_elastica) / δ_elastica,
        fraccion_q_pct = 100 * δ_q / δ_elastica,
        error_q_extremo_mm = δ_q_carga_en_extremo / mm,
        error_q_centro_mm = δ_q_carga_en_centro / mm,
        theta = θ_P + θ_q,
        I_cm4 = I / 1e-8,
        M_emp_solo_P_kNm = -P * L / kN,
        error_M_sin_mitad_kNm = -(P * L + q * L^2) / kN,
        U_sin_cruce = U_P + U_q,
        error_clapeyron_mm = 2U_total / P / mm,
    ),
    biapoyada = (
        clase = "SIN (datos de B-10); resultados NUM",
        L = L, q_kN_m = q / kN,
        delta_mm = δb / mm, delta_unidad_mm = δb_unidad / mm,
        M_max_kNm = Mb_max / kN, theta_apoyo_mrad = θb / mrad,
        cociente_voladizo = δ_q / δb,
        error_media_viga_mm = δb_mitad_carga / mm,
    ),
    celosia = (
        clase = "SIN; resultados NUM",
        L = Lc, alpha_deg = rad2deg(αc), A = Ac, A_cm2 = Ac / 1e-4, P_kN = Pc / kN, a = a, h = hc,
        N_kN = Nc / kN, n = nc, delta_mm = δc_unidad / mm, delta_matricial_mm = δc_matricial / mm,
        U = Uc, error_sen_simple_mm = δc_sen_simple / mm,
    ),
    cortante = (
        clase = "SIN (sección rectangular, κ = 5/6); NOR (E, ν)",
        kappa = κs, L_sobre_h = esbelteces, delta_V_sobre_M_pct = cociente_cortante_pct,
    ),
    brazo_sin = (
        clase = "SIN (geometría, sección y pesos de ADR-012 §4 / B-22); NOR (E, ρ); HIP (g); resultados NUM. No es el brazo del colector",
        L = Lb, alpha_deg = rad2deg(αb), A = Ab, I = Ib, A_cm2 = Ab / 1e-4, I_cm4 = Ib / 1e-8, EI = E * Ib, P = Pk, a = ak,
        q = qb, rho = ρ, g = g,
        der = (delta_mm = e_der.delta / mm, phi_mrad = e_der.phi / mrad, M_kNm = e_der.M / kN,
               V_kN = e_der.V / kN, N_kN = e_der.N / kN),
        izq = (delta_mm = e_izq.delta / mm, M_kNm = e_izq.M / kN, N_kN = e_izq.N / kN),
        solo_puntuales_delta_mm = b22.delta / mm,
        error_sin_cos_mm = e_der.delta / cos(αb) / mm, solo_puntuales_M_kNm = b22.M / kN,
        peso_propio_delta_pct = 100 * (e_der.delta - b22.delta) / e_der.delta,
        delta_matricial_mm = δb_matricial / mm,
        theta_deg = θs_deg,
        der_delta_mm = [b.der.delta / mm for b in barrido],
        der_M_kNm = [b.der.M / kN for b in barrido],
        der_N_kN = [b.der.N / kN for b in barrido],
        izq_delta_mm = [b.izq.delta / mm for b in barrido],
        izq_M_kNm = [b.izq.M / kN for b in barrido],
        izq_N_kN = [b.izq.N / kN for b in barrido],
    ),
    e00 = (
        clase = "DOC-OP (W, f: LS-3 y EuroTrough, G-02/G-03); derivadas exactas heredan DOC-OP; centroides NUM",
        W = W, f = fo, h_p = h_p, phi_r_deg = rad2deg(φ_r),
        s_arco = s_arco, s_sobre_W = s_arco / W,
        eta_arco = η_arco, eta_area = η_area, eta_foco = fo,
        eta_arco_sobre_h = η_arco / h_p,
        eta_mitad = h_p / 2,
    ),
    cdg = (
        clase = "SIN (masas relativas ficticias y ξ_G lateral); HIP (posiciones del tubo y de los brazos; eje en el tubo); posiciones del reflector y del receptor derivadas de DOC-OP",
        nombres = [c.nombre for c in componentes],
        m = [c.m for c in componentes],
        eta = [c.eta for c in componentes],
        eta_t = η_t, e_g = e_g,
        m_total = G.m, eta_G = G.eta, d = G.eta - e_g,
        eta_G_masa_en_G = G_masa_en_G.eta,
        eta_G_sin_tubo = η_G_sin_tubo,
        eta_G_tubo_doble = Gd.eta,
        par_max_por_g = par_por_g(G.m, 0.0, G.eta, e_g, π / 2),
        par_tubo_doble_por_g = par_por_g(Gd.m, 0.0, Gd.eta, e_g, π / 2),
        theta_deg = θs_cdg, par_por_g = par_barrido,
        xi_lateral = ξ_lateral, par_lateral_por_g = par_lateral,
        theta_cero_lateral_deg = rad2deg(θ_cero_lateral),
    ),
)

# κ: el mayor número de condición de las matrices reducidas resueltas
# (voladizo, celosía y brazo); el resto son fórmulas cerradas y cuadraturas
# bien condicionadas.
κ = max(κ_voladizo, κ_celosia, κ_brazo)
destino = escribir_referencia(joinpath(RAIZ, "data", "referencia", "f02.json"), documento;
                              generador = @__FILE__, fecha = FECHA, raiz = RAIZ,
                              condicion = κ)
println("escrito ", relpath(destino, RAIZ))
