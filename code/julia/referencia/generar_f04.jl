# Genera data/referencia/f04.json: ÚNICA fuente de las cifras del capítulo F04
# (shortcode `num`, ejercicios con `fuente=`, \fimdato de las figuras TikZ) y
# patrón con el que se contrasta el módulo JS del interactivo P04
# (assets/js/f04-rigidez.js, en assets/js/f04-rigidez.test.js). ADR-002.
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_f04.jl
#
# No se edita a mano. Si alguna comprobación falla, el script se detiene y no
# escribe nada. La CI lo vuelve a ejecutar y exige el mismo JSON
# (code/julia/FIM.jl/scripts/comprobar_referencias.jl).
#
# Modelos (todos en el sistema computacional 2D de ADR-012: X₂D = −z,
# Y₂D = y, giro φ = θ_x antihorario; ejes locales x̄ de i a j, ȳ = x̄ girado
# +90°; esfuerzos con el convenio de ADR-010):
#
# 1. Celosía de tres barras: geometría, propiedades, cargas y apoyos adaptados
#    de `examples/exs_bar2.py` de CALFEM Python 3.6.16 (© 2018-2026 Division of
#    Structural Mechanics, Lund University, licencia MIT). Es el caso B-07a.
# 2. Pórtico plano: adaptado de `examples/exs_beam2.py` de la misma versión
#    (MIT). Es el caso B-07b. Los pilares van de la cabeza a la base, como en
#    el original, lo que fija el signo de M (ADR-012 §4).
# 3. E04 · costilla transversal SINTÉTICA del colector: dos brazos como el de
#    B-22 (datos de la verificación de ADR-012: L = 2,8 m, α = 25°, P = 1200 N en L/2 y L; E = 210 GPa,
#    A = 4·10⁻³ m², I = 2·10⁻⁵ m⁴), simétricos respecto del eje vertical y
#    unidos en el nudo O del eje de seguimiento. Clase SIN/IDE (ADR-007): no es
#    la geometría del colector real (geometria_colector llegará en N3).
#
# Contraste independiente: cada modelo se compara, antes de escribir, con
# soluciones cerradas (resolución manual 2×2 de la celosía, flecha y momentos
# del voladizo de B-22, energía integrada a mano, equilibrio global) y con las
# salidas de CALFEM Python 3.6.16 guardadas en data/externos/calfem/: b07.json
# para los modelos 1 y 2 (B-07) y b24.json para el brazo derecho de E04 (B-24).
# Los dos contrastes son preliminares (borrador-ia) hasta que Núcleo cierre N2d.
#
# Clases de dato (ADR-007): NOR normativo, SIN sintético, IDE geometría
# idealizada, HIP hipótesis, NUM resultado numérico.

using LinearAlgebra
using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

# Escalares nulos por construcción (simetría, articulaciones): se guardan como
# 0.0 exacto tras comprobar que el residuo es de redondeo. Un residuo
# (≈ 1e-12 relativo) cambiaría entre plataformas y no admite comparación
# relativa en la CI.
function anular(x, escala; tol = 1e-9)
    abs(x) <= tol * escala || error("se esperaba un valor nulo y se obtiene $x (escala $escala)")
    return 0.0
end
anular_vec(v, escala; tol = 1e-9) = [abs(x) <= tol * escala ? 0.0 : x for x in v]
filas(M) = [collect(M[i, :]) for i in axes(M, 1)]
# Modo de mecanismo en forma canónica e independiente de la plataforma: dividido
# por su máximo valor absoluto y con la primera componente significativa
# positiva. (FIM.jl normaliza con el elemento de mayor módulo, que en un modo
# simétrico puede alternar entre dos componentes iguales salvo redondeo.)
function modo_canonico(m)
    v = m ./ maximum(abs, m)
    k = findfirst(x -> abs(x) > 1e-6, v)
    return anular_vec(sign(v[k]) .* v, 1.0; tol = 1e-10)
end

# Factor de amplificación del redondeo al recuperar M con las derivadas de
# Hermite (cancelación entre los términos de v̄″): Σ|términos| / max|M| del
# elemento. Multiplica κ en la tolerancia de reproducibilidad.
function amplificacion_hermite(ex, ey, ue; E, I, Mmax)
    L, _, _ = geometria_barra2d(ex, ey)
    _, v1, φ1, _, v2, φ2 = transformacion_viga2d(ex, ey) * ue
    terminos = E * I / L^2 * (6abs(v1) + 4L * abs(φ1) + 6abs(v2) + 2L * abs(φ2))
    return Mmax > 0 ? max(1.0, terminos / Mmax) : 1.0
end

# =====================================================================
# 1 · Celosía de tres barras (exs_bar2 de CALFEM, adaptado; MIT)
# =====================================================================
"""
    resolver_celosia(; barras = [1, 2, 3], prescritos = [1, 2, 3, 4, 7, 8])

Celosía de 4 nudos y 3 barras articuladas del problema resuelto 1. `barras`
y `prescritos` permiten quitar barras y apoyos (interactivo P04). Devuelve el
modelo, el diagnóstico de la rigidez reducida y, si no es un mecanismo, los
desplazamientos, las reacciones y los axiles.
"""
function resolver_celosia(; barras = [1, 2, 3], prescritos = [1, 2, 3, 4, 7, 8])
    #region celosia_datos
    coord = [0.0 0.0; 0.0 1.2; 1.6 0.0; 1.6 1.2]   # m; fila n = (X₂D, Y₂D) del nudo n
    conect = [1 3; 3 4; 2 3]                        # fila e = (nudo i, nudo j)
    E = 200e9                                       # Pa
    A = [6.0e-4, 3.0e-4, 10.0e-4]                   # m², uno por barra
    gdl = numerar_gdl(4, 2)                         # gdl[n, :] = (u_X, u_Y) del nudo n
    f = zeros(8)
    f[gdl[3, 2]] = -80e3                            # N: 80 kN según −Y₂D en el nudo 3
    # prescritos = [1, 2, 3, 4, 7, 8]               # nudos 1, 2 y 4 articulados
    #endregion
    #region celosia_ensamblaje
    K = zeros(8, 8)
    for e in barras
        nodos = conect[e, :]
        ex, ey = coordenadas_elemento(coord, nodos)
        Ke = rigidez_barra2d(ex, ey; E = E, A = A[e])
        ensamblar!(K, gdl_elemento(gdl, nodos), Ke)
    end
    #endregion
    diag = diagnosticar_rigidez(K, prescritos)
    base = (; coord, conect, E, A, gdl, f, K, prescritos, diag)
    if diag.rango < length(diag.libres) || !isempty(diag.sin_rigidez)
        mensaje = try
            resolver(K, f, prescritos)
            error("se esperaba un mecanismo")
        catch err
            err isa MecanismoError || rethrow()
            sprint(showerror, err)
        end
        return merge(base, (; mecanismo = true, mensaje))
    end
    #region celosia_resolucion
    u, r = resolver(K, f, prescritos)               # u [m]; r = K u − f: reacciones [N]
    N = zeros(3)
    for e in barras
        nodos = conect[e, :]
        ex, ey = coordenadas_elemento(coord, nodos)
        ue = extraer_desplazamientos(gdl_elemento(gdl, nodos), u)
        N[e] = esfuerzos_barra2d(ex, ey, ue; E = E, A = A[e])   # N > 0 a tracción
    end
    #endregion
    return merge(base, (; mecanismo = false, u, r, N))
end

cel = resolver_celosia()
@assert !cel.mecanismo

# Elemento 3 (nudos 2 → 3), el inclinado del triángulo 3-4-5: L = 2 m,
# c = 0,8, s = −0,6, EA/L = 10⁸ N/m. Matrices para la teoría (3.2 y 3.3).
ex3, ey3 = coordenadas_elemento(cel.coord, cel.conect[3, :])
L3, c3, s3 = geometria_barra2d(ex3, ey3)
k3 = cel.E * cel.A[3] / L3
T3 = transformacion_barra2d(ex3, ey3)
Kl3 = rigidez_local_barra2d(cel.E, cel.A[3], L3)
Ke3 = rigidez_barra2d(ex3, ey3; E = cel.E, A = cel.A[3])
Lb = [geometria_barra2d(coordenadas_elemento(cel.coord, cel.conect[e, :])...)[1] for e in 1:3]
kb = [cel.E * cel.A[e] / Lb[e] for e in 1:3]

# ---- contraste independiente: resolución manual del sistema 2×2 ----
# Libres: u_X3 (gdl 5) y u_Y3 (gdl 6). Contribuciones a mano (EA/L·[c² cs; cs s²]):
# barra 1 (c = 1, s = 0), barra 2 (c = 0, s = 1), barra 3 (c = 0,8, s = −0,6).
K55 = kb[1] + kb[3] * 0.64
K56 = kb[3] * (-0.48)
K66 = kb[2] + kb[3] * 0.36
@assert isapprox(cel.K[5, 5], K55; rtol = 1e-14) && isapprox(cel.K[5, 6], K56; rtol = 1e-14) &&
        isapprox(cel.K[6, 6], K66; rtol = 1e-14)
detK = K55 * K66 - K56^2
uX3 = (K66 * 0.0 - K56 * (-80e3)) / detK          # regla de Cramer
uY3 = (K55 * (-80e3) - K56 * 0.0) / detK
κ_cel = cel.diag.condicion
rt_cel = rtol_resolucion(κ_cel)
@assert isapprox(cel.u[5], uX3; rtol = rt_cel) && isapprox(cel.u[6], uY3; rtol = rt_cel)
# Equilibrio global: Σ reacciones + Σ cargas = 0 (fuerzas) y momentos respecto del nudo 1.
Rx = sum(cel.r[cel.gdl[n, 1]] for n in (1, 2, 4))
Ry = sum(cel.r[cel.gdl[n, 2]] for n in (1, 2, 4))
@assert abs(Rx) <= 1e-9 * 80e3 && isapprox(Ry, 80e3; rtol = 1e-12)
Mo = sum(cel.coord[n, 1] * (cel.r[cel.gdl[n, 2]] + cel.f[cel.gdl[n, 2]]) -
         cel.coord[n, 2] * (cel.r[cel.gdl[n, 1]] + cel.f[cel.gdl[n, 1]]) for n in 1:4)
@assert abs(Mo) <= 1e-9 * 80e3 * 1.6
# Equilibrio del nudo 3 con los axiles (independiente de K): Σ N·(dirección hacia fuera) + f = 0.
dirs = [[-1.0, 0.0], [0.0, 1.0], [-0.8, 0.6]]          # del nudo 3 hacia el otro extremo de cada barra
eq3 = sum(cel.N[e] * dirs[e] for e in 1:3) + [0.0, -80e3]
@assert norm(eq3) <= 1e-9 * 80e3
# Energía: ½ uᵀ f (trabajo de las cargas, Clapeyron) = Σ N² L / (2 E A).
U_cel = dot(cel.u, cel.f) / 2
U_bar = sum(cel.N[e]^2 * Lb[e] / (2 * cel.E * cel.A[e]) for e in 1:3)
@assert isapprox(U_cel, U_bar; rtol = rt_cel)

# =====================================================================
# P04 · Interactivo: quitar barras y apoyos de la celosía
# =====================================================================
configs = [
    (id = "base", texto = "Tres barras; nudos 1, 2 y 4 articulados", barras = [1, 2, 3], prescritos = [1, 2, 3, 4, 7, 8]),
    (id = "sin_b1", texto = "Sin la barra 1", barras = [2, 3], prescritos = [1, 2, 3, 4, 7, 8]),
    (id = "sin_b2", texto = "Sin la barra 2", barras = [1, 3], prescritos = [1, 2, 3, 4, 7, 8]),
    (id = "sin_b1_b2", texto = "Sin las barras 1 y 2", barras = [3], prescritos = [1, 2, 3, 4, 7, 8]),
    (id = "nudo4_ux_libre", texto = "Nudo 4 con u_X libre (deslizadera vertical)", barras = [1, 2, 3], prescritos = [1, 2, 3, 4, 8]),
    (id = "nudo2_uy_libre", texto = "Nudo 2 con u_Y libre (deslizadera horizontal)", barras = [1, 2, 3], prescritos = [1, 2, 3, 7, 8]),
]
p04 = map(configs) do c
    s = resolver_celosia(; barras = c.barras, prescritos = c.prescritos)
    d = s.diag
    comun = (id = c.id, texto = c.texto, barras = c.barras, prescritos = c.prescritos,
             libres = d.libres, rango = d.rango, sin_rigidez = d.sin_rigidez,
             mecanismo = s.mecanismo)
    if s.mecanismo
        merge(comun, (modo = modo_canonico(d.modos[:, 1]), condicion = nothing))
    else
        merge(comun, (u = s.u, u_mm = s.u .* 1e3, N_kN = s.N ./ 1e3,
                      r_kN = anular_vec(s.r, 80e3; tol = 1e-9) ./ 1e3, condicion = d.condicion))
    end
end
@assert [c.mecanismo for c in p04] == [false, false, false, true, true, false]
κ_p04 = maximum(c.condicion for c in p04 if !c.mecanismo)

# =====================================================================
# 2 · Pórtico plano (exs_beam2 de CALFEM, adaptado; MIT)
# =====================================================================
#region portico_datos
coord_p = [0.0 0.0; 0.0 4.0; 6.0 4.0; 6.0 0.0]      # m; nudos 1–4
conect_p = [2 1; 3 4; 2 3]          # pilares de cabeza a base (como en CALFEM) y dintel
E_p = 200e9                          # Pa
A_p = [2e-3, 2e-3, 6e-3]             # m²
I_p = [1.6e-5, 1.6e-5, 5.4e-5]       # m⁴
q_p = [0.0, 0.0, -10e3]              # N/m según ȳ local (dintel: 10 kN/m hacia abajo)
gdl_p = numerar_gdl(4, 3)            # (u_X, u_Y, φ) por nudo
f_p = zeros(12)
f_p[gdl_p[2, 1]] = 2e3               # N: 2 kN según +X₂D en el nudo 2
prescritos_p = [gdl_p[1, :]; gdl_p[4, 1:2]]   # nudo 1 empotrado; nudo 4 articulado
#endregion
#region portico_ensamblaje
K_p = zeros(12, 12)
for e in 1:3
    nodos = conect_p[e, :]
    ex, ey = coordenadas_elemento(coord_p, nodos)
    Ke = rigidez_viga2d(ex, ey; E = E_p, A = A_p[e], I = I_p[e])
    fe = cargas_nodales_equivalentes_viga2d(ex, ey; qy = q_p[e])
    ensamblar!(K_p, f_p, gdl_elemento(gdl_p, nodos), Ke, fe)
end
u_p, r_p = resolver(K_p, f_p, prescritos_p)
#endregion
f_p_aplicadas = zeros(12); f_p_aplicadas[gdl_p[2, 1]] = 2e3
fe_dintel = cargas_nodales_equivalentes_viga2d(coordenadas_elemento(coord_p, [2, 3])...; qy = q_p[3])
esf_p = map(1:3) do e
    nodos = conect_p[e, :]
    ex, ey = coordenadas_elemento(coord_p, nodos)
    ue = extraer_desplazamientos(gdl_elemento(gdl_p, nodos), u_p)
    esfuerzos_viga2d(ex, ey, ue; E = E_p, A = A_p[e], I = I_p[e], n = 21, qy = q_p[e])
end
κ_p = diagnosticar_rigidez(K_p, prescritos_p).condicion
amp_p = maximum(1:3) do e
    nodos = conect_p[e, :]
    ex, ey = coordenadas_elemento(coord_p, nodos)
    ue = extraer_desplazamientos(gdl_elemento(gdl_p, nodos), u_p)
    amplificacion_hermite(ex, ey, ue; E = E_p, I = I_p[e], Mmax = maximum(abs, esf_p[e].M))
end
# ---- contraste independiente ----
# Equilibrio global de fuerzas y de momentos respecto del nudo 1 (cargas reales:
# 2 kN en el nudo 2 y 60 kN repartidos en el dintel, resultante en X = 3 m).
RX_p = r_p[gdl_p[1, 1]] + r_p[gdl_p[4, 1]]
RY_p = r_p[gdl_p[1, 2]] + r_p[gdl_p[4, 2]]
@assert isapprox(RX_p, -2e3; rtol = 1e-10) && isapprox(RY_p, 60e3; rtol = 1e-10)
M1_p = r_p[gdl_p[1, 3]] + 6.0 * r_p[gdl_p[4, 2]] - 0.0 * r_p[gdl_p[4, 1]] -
       4.0 * 2e3 + (-60e3) * 3.0
@assert abs(M1_p) <= 1e-9 * 60e3 * 6
# Articulación del nudo 4: M = 0 en el extremo j del pilar derecho.
@assert abs(esf_p[2].M[end]) <= 1e-9 * maximum(abs, esf_p[3].M) * amp_p
# Equilibrio de momentos del nudo 2, extremo i del pilar izquierdo y del dintel:
# la acción de cada barra sobre el nudo es +M(0) (ADR-010), así que
# M_pilar(0) + M_dintel(0) = 0. Es la continuidad del flector en la esquina: la
# fibra ȳ < 0 del pilar (2 → 1) es la exterior y la del dintel, la interior.
@assert abs(esf_p[1].M[1] + esf_p[3].M[1]) <= 1e-8 * maximum(abs, esf_p[3].M) * amp_p
# dM/dx̄ = −V en el dintel (diferencias centradas; M parabólico, exacto).
xd, Md, Vd = esf_p[3].x, esf_p[3].M, esf_p[3].V
dM = (Md[3:end] .- Md[1:end-2]) ./ (xd[3:end] .- xd[1:end-2])
@assert maximum(abs, dM .+ Vd[2:end-1]) <= 1e-7 * maximum(abs, Vd) * amp_p
# Máximo del flector positivo del dintel: donde V = 0.
L_d = 6.0
q_d = -q_p[3]
x_V0 = -Vd[1] / q_d                   # dV/dx̄ = −q_ȳ = +q ⇒ V(x) = V(0) + q x; V = 0 en x = −V(0)/q
# M(x) = M(0) − ∫V = M(0) − V(0) x − q x²/2  (dM/dx̄ = −V)
M_max_d = Md[1] - Vd[1] * x_V0 - q_d * x_V0^2 / 2
@assert 0 < x_V0 < L_d
@assert M_max_d >= maximum(Md) - 1e-9 * maximum(abs, Md) * amp_p
@assert esf_p[3].x[11] == 3.0 && esf_p[3].M[11] < M_max_d

# =====================================================================
# Contraste independiente con CALFEM Python 3.6.16 (B-07; datos del PR #26,
# data/externos/calfem/b07.json, generados fuera de FIM con calfem-python).
# Se comparan bloques completos en norma infinito con la tolerancia de la
# resolución (κ) y, en M, con el factor de amplificación de Hermite. En el JSON
# solo se guarda el resultado (no las diferencias, que son de redondeo y
# cambiarían entre plataformas).
# =====================================================================
const CALFEM_B07 = joinpath(RAIZ, "data", "externos", "calfem", "b07.json")
const CALFEM_B24 = joinpath(RAIZ, "data", "externos", "calfem", "b24.json")
calfem = leer_referencia(CALFEM_B07)["casos"]
difrel(a, b) = maximum(abs, a .- b) / maximum(abs, b)
cb = calfem["exs_bar2"]
@assert cb["modelo"]["gdl_prescritos"] == cel.prescritos
@assert all(isapprox.(reduce(vcat, cb["modelo"]["nudos"]), vec(permutedims(cel.coord)); rtol = 0, atol = 0))
tol_cel = rtol_resolucion(κ_cel)
dif_cel = (u = difrel(cel.u, Float64.(cb["resultados"]["desplazamientos"])),
           N = difrel(cel.N, [Float64(e["N"][1]) for e in cb["resultados"]["esfuerzos"]]),
           r = difrel(cel.r, Float64.(cb["resultados"]["reacciones"])))
@assert all(<=(tol_cel), values(dif_cel)) "B-07 exs_bar2: $(dif_cel) > $(tol_cel)"
cp = calfem["exs_beam2"]
@assert cp["modelo"]["gdl_prescritos"] == prescritos_p
@assert cp["modelo"]["puntos_por_elemento"] == 21
tol_p = rtol_resolucion(κ_p)
dif_p_u = difrel(u_p, Float64.(cp["resultados"]["desplazamientos"]))
@assert dif_p_u <= tol_p "B-07 exs_beam2: u $(dif_p_u) > $(tol_p)"
for e in 1:3
    ce = cp["resultados"]["esfuerzos"][e]
    for (k, v) in (("N", esf_p[e].N), ("V", esf_p[e].V), ("M", esf_p[e].M))
        d = difrel(v, Float64.(ce[k]))
        @assert d <= tol_p * amp_p "B-07 exs_beam2: elemento $e, $k: $d > $(tol_p * amp_p)"
    end
end

# =====================================================================
# 3 · E04 · Costilla transversal sintética (dos brazos de B-22)
# =====================================================================
"""
    resolver_costilla(; θ = 0.0, kφ = Inf)

Costilla simétrica de dos brazos (SIN/IDE) unida al eje de seguimiento en el
nudo 1 (O). `θ` [rad]: giro de seguimiento alrededor de +x (antihorario en
el dibujo, ADR-012). `kφ` [N·m/rad]: rigidez del muelle de giro que
representa la estructura central hasta el accionamiento (especificación §7);
`Inf` = giro impedido (caso base), `0` = giro libre (mecanismo).
"""
function resolver_costilla(; θ = 0.0, kφ = Inf)
    #region costilla_datos
    L, α, P = 2.8, deg2rad(25), 1200.0       # m, rad, N (SIN, datos del brazo de B-22)
    E, A, I = 210e9, 4e-3, 2e-5              # Pa (NOR), m², m⁴ (SIN)
    R = [cos(θ) -sin(θ); sin(θ) cos(θ)]      # giro de seguimiento θ alrededor de +x
    der = [cos(α), sin(α)]                   # brazo derecho, alejándose del eje
    izq = [-cos(α), sin(α)]                  # brazo izquierdo (simétrico)
    puntos = [[0.0, 0.0], L / 2 * der, L * der, L / 2 * izq, L * izq]
    coord = permutedims(reduce(hcat, [R * p for p in puntos]))   # nudos 1 (O) a 5
    conect = [1 2; 2 3; 1 4; 4 5]            # vigas-pórtico orientadas desde O
    gdl = numerar_gdl(5, 3)                  # (u_X, u_Y, φ) por nudo: 15 gdl
    f = zeros(15)
    for n in 2:5
        f[gdl[n, 2]] = -P                    # pesos verticales en los apoyos de espejo
    end
    #endregion
    #region costilla_ensamblaje
    K = zeros(15, 15)
    for e in 1:4
        nodos = conect[e, :]
        ex, ey = coordenadas_elemento(coord, nodos)
        ensamblar!(K, gdl_elemento(gdl, nodos), rigidez_viga2d(ex, ey; E = E, A = A, I = I))
    end
    #endregion
    #region costilla_contorno
    if isinf(kφ)
        prescritos = gdl[1, :]               # O: u_X = u_Y = 0 y giro impedido
    else
        prescritos = gdl[1, 1:2]             # O: u_X = u_Y = 0; el giro, con el muelle
        kφ > 0 && ensamblar!(K, [gdl[1, 3]], fill(Float64(kφ), 1, 1))
    end
    #endregion
    diag = diagnosticar_rigidez(K, prescritos)
    base = (; L, α, P, E, A, I, θ, kφ, coord, conect, gdl, f, K, prescritos, diag)
    if diag.rango < length(diag.libres) || !isempty(diag.sin_rigidez)
        mensaje = try
            resolver(K, f, prescritos; gdl = gdl, coord = coord)
            error("se esperaba un mecanismo")
        catch err
            err isa MecanismoError || rethrow()
            sprint(showerror, err)
        end
        return merge(base, (; mecanismo = true, mensaje))
    end
    #region costilla_resolucion
    u, r = resolver(K, f, prescritos; gdl = gdl, coord = coord)
    esf = map(1:4) do e
        nodos = conect[e, :]
        ex, ey = coordenadas_elemento(coord, nodos)
        ue = extraer_desplazamientos(gdl_elemento(gdl, nodos), u)
        esfuerzos_viga2d(ex, ey, ue; E = E, A = A, I = I, n = 2)   # N, V, M (convenio de signos del curso)
    end
    #endregion
    return merge(base, (; mecanismo = false, u, r, esf))
end

e04 = resolver_costilla()
@assert !e04.mecanismo
(; L, α, P, E, A, I, gdl) = e04
c, s = cos(α), sin(α)
κ_e04 = e04.diag.condicion
rt_e04 = rtol_resolucion(κ_e04)
amp_e04 = maximum(1:4) do e
    nodos = e04.conect[e, :]
    ex, ey = coordenadas_elemento(e04.coord, nodos)
    ue = extraer_desplazamientos(gdl_elemento(gdl, nodos), e04.u)
    amplificacion_hermite(ex, ey, ue; E = E, I = I, Mmax = maximum(abs, e04.esf[e].M))
end

# ---- contraste con la solución analítica de B-22 (verificación de ADR-012) ----
# Flecha normal de la punta (según −ȳ del brazo derecho), por superposición del voladizo:
δ_ana = P * c * (L^3 / 3 + (L / 2)^2 * (3L - L / 2) / 6) / (E * I)
ybar_der = [-s, c]                                       # ȳ del brazo derecho
δ_num = -dot(e04.u[gdl[3, 1:2]], ybar_der)
@assert isapprox(δ_num, δ_ana; rtol = rt_e04)
# Acortamiento axil de la punta (según x̄): N L/(EA) por tramos, N = −2P s y −P s.
a_ana = -(2P * s * L / 2 + P * s * L / 2) / (E * A)
a_num = dot(e04.u[gdl[3, 1:2]], [c, s])
@assert isapprox(a_num, a_ana; rtol = rt_e04 * δ_ana / abs(a_ana) + rt_e04)
# Momento de empotramiento del brazo derecho y del izquierdo (orientados desde O):
M_emp_ana = -P * (L / 2 + L) * c                       # tracciona la fibra superior
M_der = e04.esf[1].M[1]
M_izq = e04.esf[3].M[1]
rt_M = rt_e04 * amp_e04
@assert isapprox(M_der, M_emp_ana; rtol = rt_M)
@assert isapprox(M_izq, -M_emp_ana; rtol = rt_M)        # ȳ del brazo izquierdo apunta hacia abajo
# N y V por tramos en el brazo derecho; relaciones de simetría en el izquierdo.
@assert isapprox(e04.esf[1].N[1], -2P * s; rtol = rt_M) && isapprox(e04.esf[2].N[1], -P * s; rtol = rt_M)
@assert isapprox(e04.esf[1].V[1], -2P * c; rtol = rt_M) && isapprox(e04.esf[2].V[1], -P * c; rtol = rt_M)
@assert isapprox(e04.esf[3].N[1], e04.esf[1].N[1]; rtol = rt_M)
@assert isapprox(e04.esf[3].V[1], -e04.esf[1].V[1]; rtol = rt_M)
# Equilibrio global: R_Y(O) = 4P, R_X(O) = 0, momento de reacción en O nulo (simetría).
RX_e = e04.r[gdl[1, 1]]; RY_e = e04.r[gdl[1, 2]]; Mφ_e = e04.r[gdl[1, 3]]
@assert isapprox(RY_e, 4P; rtol = 1e-12)
RX_e = anular(RX_e, 4P)
Mφ_e = anular(Mφ_e, 4P * L)
# Simetría de la respuesta: u_X(5) = −u_X(3), u_Y(5) = u_Y(3), φ(5) = −φ(3).
u3 = e04.u[gdl[3, :]]; u5 = e04.u[gdl[5, :]]
@assert isapprox(u5, [-u3[1], u3[2], -u3[3]]; rtol = rt_e04)
# Energía: ½ uᵀ f = 2 × ∫ (M²/2EI + N²/2EA) ds del voladizo, integrada a mano.
# Tramo 1 (0 ≤ s ≤ L/2): M = −P c (3L/2 − 2s), N = −2P s; tramo 2: M = −P c (L − s), N = −P s.
∫cuad(a, b, x0, x1) = ((a - b * x0)^3 - (a - b * x1)^3) / (3b)      # ∫ (a − b x)² dx
U_brazo = (P * c)^2 * (∫cuad(1.5L, 2.0, 0.0, L / 2) + ∫cuad(L, 1.0, L / 2, L)) / (2E * I) +
          ((2P * s)^2 * L / 2 + (P * s)^2 * L / 2) / (2E * A)
U_e04 = dot(e04.u, e04.f) / 2
@assert isapprox(U_e04, 2U_brazo; rtol = rt_e04)

# ---- error típico (ejercicio «detecta el error»): ensamblar K̄ sin transformar ----
# Cada K̄ local colocada sin girar sigue cumpliendo ΣF_X = ΣF_Y = 0 en el
# elemento, pero no el equilibrio de momentos con la geometría real: el
# momento de reacción en O deja de ser nulo y la flecha cambia. Solo los
# elementos con β = 0 (orientados según +X₂D) no se ven afectados: el brazo
# izquierdo (β = 180° − α) tampoco lo estaría con α = 0.
K_mal = zeros(15, 15)
for e in 1:4
    nodos = e04.conect[e, :]
    ex, ey = coordenadas_elemento(e04.coord, nodos)
    Lm, _, _ = geometria_barra2d(ex, ey)
    ensamblar!(K_mal, gdl_elemento(gdl, nodos), rigidez_local_viga2d(E, A, I, Lm))
end
u_mal, r_mal = resolver(K_mal, e04.f, gdl[1, :])
RY_mal = r_mal[gdl[1, 2]]
RX_mal = r_mal[gdl[1, 1]]
Mφ_mal = r_mal[gdl[1, 3]]
@assert isapprox(RY_mal, 4P; rtol = 1e-10)             # ΣF_Y se sigue cumpliendo
RX_mal = anular(RX_mal, 4P)                             # ΣF_X también
# Momentos respecto de O con la geometría real: cargas (0 por simetría) + reacción ≠ 0.
@assert abs(Mφ_mal) > 1e-3 * P * L                     # el error se detecta
# La flecha normal de la punta coincide con la correcta: en este modelo cada
# brazo es un voladizo horizontal con la carga entera transversal, y su
# proyección sobre ȳ da P cos α (...)/EI. No sirve para detectar el error.
@assert isapprox(-dot(u_mal[gdl[3, 1:2]], ybar_der), δ_ana; rtol = 1e-10)

# ---- muelle de giro finito con carga simétrica: el giro de O es nulo ----
kφ_sin = 5e5                                            # N·m/rad (SIN; k_φ ≈ GJ/ℓ, HIP)
e04_k = resolver_costilla(; kφ = kφ_sin)
@assert !e04_k.mecanismo
φO_k = anular(e04_k.u[gdl[1, 3]], abs(u3[3]))
@assert isapprox(e04_k.u[gdl[3, :]], u3; rtol = rtol_resolucion(e04_k.diag.condicion))

# ---- k_φ = 0: mecanismo de giro alrededor de O (especificación §7) ----
e04_0 = resolver_costilla(; kφ = 0.0)
@assert e04_0.mecanismo
d0 = e04_0.diag
@assert length(d0.libres) - d0.rango == 1
id0 = identificar_modo(d0.modos[:, 1], gdl, e04_0.coord)
@assert id0.tipo === :giro && id0.nudo_centro == 1
# La carga no activa el mecanismo (es «compatible»): su momento respecto de O es nulo.
Mcarga0 = sum(e04.coord[n, 1] * e04.f[gdl[n, 2]] for n in 1:5)
Mcarga0 = anular(Mcarga0, 4P * L)

# ---- orientación θ = 30° (SIN) con giro impedido y con muelle ----
# Especificación §3.2 (decisión del profesor del 2026-11-28): O está en el eje
# del tubo de torsión y no se impone e_g = η_G. Con θ ≠ 0 las cargas tienen un
# momento gravitatorio M_g respecto de O (acción exterior, antihorario
# positivo), distinto de la rigidez k_φ y del par del accionamiento. Con el giro
# impedido, la reacción es −M_g; con un muelle finito, la sección gira
# φ_O = M_g/k_φ (error de seguimiento). No se supone que k_φ compense el peso.
θ30 = deg2rad(30)
e04_t = resolver_costilla(; θ = θ30)
@assert !e04_t.mecanismo
Mφ_t = e04_t.r[gdl[1, 3]]
Mg_t = sum(e04_t.coord[n, 1] * (-P) for n in 2:5)        # M_g = Σ X_i·(−P): momento de las cargas respecto de O
@assert isapprox(Mg_t, 3P * L * s * sin(θ30); rtol = 1e-12) # = 3PL sen α sen θ > 0 con θ > 0
Mφ_t_ana = -Mg_t                                         # reacción con el giro impedido
# Forma de la especificación §3.2: M_g = m g (η_G − e_g) sen θ, con m g = 4P y
# η_G − e_g la altura del centro de gravedad de las cargas sobre O con θ = 0
# (aquí ξ_G = 0 por simetría): η_G − e_g = 3L sen α / 4.
mg = 4P
d_G = sum(e04.coord[n, 2] for n in 2:5) / 4                 # altura de G sobre O (θ = 0)
@assert isapprox(d_G, 3L * s / 4; rtol = 1e-14)
@assert isapprox(Mg_t, mg * d_G * sin(θ30); rtol = 1e-12)
@assert isapprox(Mφ_t, Mφ_t_ana; rtol = 1e-10)
@assert isapprox(Mφ_t, sum(e04_t.coord[n, 1] * P for n in 2:5); rtol = 1e-10)
e04_tk = resolver_costilla(; θ = θ30, kφ = kφ_sin)
φO_tk = e04_tk.u[gdl[1, 3]]
@assert isapprox(kφ_sin * φO_tk, Mg_t; rtol = rtol_resolucion(e04_tk.diag.condicion))   # φ_O = M_g/k_φ
amp_t = maximum(1:4) do e
    nodos = e04_t.conect[e, :]
    ex, ey = coordenadas_elemento(e04_t.coord, nodos)
    ue = extraer_desplazamientos(gdl_elemento(gdl, nodos), e04_t.u)
    amplificacion_hermite(ex, ey, ue; E = E, I = I, Mmax = maximum(abs, e04_t.esf[e].M))
end

# ---- contraste B-24: brazo derecho de E04 frente a CALFEM (brazo de B-22, n = 4) ----
# CALFEM resuelve el mismo brazo con 4 elementos; con cargas nodales y elementos
# de Euler–Bernoulli, los valores nodales son exactos con cualquier malla que
# contenga los nudos cargados: se comparan en O, L/2 y la punta (nudos 1, 3 y 5
# de CALFEM; 1, 2 y 3 de E04). Los esfuerzos, en los extremos de cada tramo.
c24 = leer_referencia(CALFEM_B24)["casos"]["brazo_b22"]
d24 = c24["modelo"]["datos"]
@assert (d24["L"], d24["alpha_grados"], d24["P"], d24["E"], d24["A"], d24["I"]) == (L, rad2deg(α), P, E, A, I)
u24 = Float64.(c24["resultados"]["desplazamientos"])
mio = vcat(e04.u[gdl[1, :]], e04.u[gdl[2, :]], e04.u[gdl[3, :]])
suyo = vcat(u24[1:3], u24[7:9], u24[13:15])
# Tolerancia: con el mayor de los dos κ, el de E04 y el del brazo de CALFEM con
# 4 elementos (que se estima ensamblando ese mismo modelo con FIM.jl, porque
# b24.json no guarda κ). Los datos externos están congelados en el repositorio.
K24 = zeros(15, 15)
nudos24 = [[0.0, 0.0] .+ s24 .* [c, s] for s24 in Float64.(c24["modelo"]["s"])]
coord24 = permutedims(reduce(hcat, nudos24))
gdl24 = numerar_gdl(5, 3)
for e in 1:4
    ex, ey = coordenadas_elemento(coord24, [e, e + 1])
    ensamblar!(K24, gdl_elemento(gdl24, [e, e + 1]), rigidez_viga2d(ex, ey; E = E, A = A, I = I))
end
κ_b24 = diagnosticar_rigidez(K24, gdl24[1, :]).condicion
tol24 = rtol_resolucion(max(κ_e04, κ_b24))
dif24_u = difrel(mio, suyo)
@assert dif24_u <= tol24 "B-24: u $(dif24_u) > $(tol24)"
e24 = c24["resultados"]["esfuerzos"]
for (k, f) in (("N", :N), ("V", :V), ("M", :M))
    mio_k = [getfield(e04.esf[1], f)[1], getfield(e04.esf[2], f)[1], getfield(e04.esf[2], f)[end]]
    suyo_k = [Float64(e24[1][k][1]), Float64(e24[3][k][1]), Float64(e24[4][k][end])]
    d = maximum(abs, mio_k .- suyo_k) / maximum(abs, suyo_k)
    @assert d <= tol24 * amp_e04 "B-24: $k $(d) > $(tol24 * amp_e04)"
end

# κ declarado para la reproducibilidad: el mayor de las resoluciones guardadas,
# multiplicado por el factor de amplificación de Hermite cuando se guardan M y V.
condicion = maximum([κ_cel, κ_p04, κ_p * amp_p, κ_e04 * amp_e04,
                     e04_k.diag.condicion * amp_e04, e04_t.diag.condicion * amp_t,
                     e04_tk.diag.condicion * amp_t])

# =====================================================================
# Documento
# =====================================================================
kN, mm, MN = 1e3, 1e-3, 1e6
# M nulo por construcción en los extremos libres (punta de los brazos): 0.0 exacto.
esfuerzos_nodo(esf) = (N_kN = [esf.N[1], esf.N[end]] ./ kN, V_kN = [esf.V[1], esf.V[end]] ./ kN,
                       M_kNm = anular_vec([esf.M[1], esf.M[end]], maximum(abs, esf.M)) ./ kN)

documento = (
    capitulo = "F04",
    clases_de_dato = "ADR-007: NOR normativo, SIN sintético, IDE geometría idealizada, HIP hipótesis, NUM resultado numérico",
    presentacion = "Claves sin sufijo en SI (m, N, N·m, Pa, rad, J); sufijos de presentación: _mm, _kN, _kNm, _MN (MN/m), _1e8 (unidades de 10⁸ N/m), _grados",
    sistemas = "Computacional 2D de ADR-012 (X₂D = −z, Y₂D = y, φ = θ_x antihorario); x̄ de i a j, ȳ = x̄ girado +90°; N, V, M de ADR-010",
    celosia = (
        clase = "SIN: datos adaptados de examples/exs_bar2.py de CALFEM Python 3.6.16 (© 2018-2026 Division of Structural Mechanics, Lund University, MIT); resultados NUM",
        caso_benchmark = "B-07 (exs_bar2)",
        coord = filas(cel.coord), conect = filas(cel.conect),
        E = cel.E, E_GPa = cel.E / 1e9, A = cel.A, A_cm2 = cel.A .* 1e4,
        L = Lb, k_MN = kb ./ MN,
        P_kN = -cel.f[cel.gdl[3, 2]] / kN,
        gdl = filas(cel.gdl), prescritos = cel.prescritos, libres = cel.diag.libres,
        n_gdl = 8, n_libres = length(cel.diag.libres),
        gdl_uy_nudo3 = cel.gdl[3, 2],
        e3 = (
            L = L3, c = c3, s = s3, k_1e8 = k3 / 1e8, k_MN = k3 / MN,
            beta_grados = rad2deg(atan(s3, c3)),
            T = filas(T3), Klocal_1e8 = filas(Kl3 ./ 1e8), Ke_1e8 = filas(Ke3 ./ 1e8),
            Ke12_MN = Ke3[1, 2] / MN, Ke11_MN = Ke3[1, 1] / MN, Ke22_MN = Ke3[2, 2] / MN,
            c2 = c3^2, cs = c3 * s3, s2 = s3^2,
            gdl = gdl_elemento(cel.gdl, cel.conect[3, :]),
        ),
        K_MN = filas(cel.K ./ MN),
        KLL_MN = filas(cel.K[5:6, 5:6] ./ MN),
        K55_MN = cel.K[5, 5] / MN, K56_MN = cel.K[5, 6] / MN, K66_MN = cel.K[6, 6] / MN,
        det_KLL = detK, det_KLL_MN2 = detK / MN^2, producto_diagonal_MN2 = K55 * K66 / MN^2,
        u = cel.u, u_mm = cel.u .* 1e3,
        uX3_mm = cel.u[5] * 1e3, uY3_mm = cel.u[6] * 1e3,
        r_kN = anular_vec(cel.r, 80e3) ./ kN,
        N_kN = cel.N ./ kN,
        tension_MPa = cel.N ./ cel.A ./ 1e6,
        U = U_cel,
        condicion = κ_cel,
        rango_K = rank(cel.K),
    ),
    p04 = (
        clase = "SIN (modificaciones docentes de la celosía); resultados NUM",
        configuraciones = p04,
    ),
    portico = (
        clase = "SIN: datos adaptados de examples/exs_beam2.py de CALFEM Python 3.6.16 (MIT); resultados NUM",
        caso_benchmark = "B-07 (exs_beam2)",
        coord = filas(coord_p), conect = filas(conect_p),
        luz = coord_p[3, 1] - coord_p[2, 1], altura = coord_p[2, 2] - coord_p[1, 2],
        E = E_p, E_GPa = E_p / 1e9, A = A_p, I = I_p, A_cm2 = A_p .* 1e4, I_cm4 = I_p .* 1e8,
        q = q_p, q_kN_m = -q_p[3] / kN, H_kN = f_p_aplicadas[gdl_p[2, 1]] / kN, carga_dintel_kN = -q_p[3] * (coord_p[3, 1] - coord_p[2, 1]) / kN,
        prescritos = prescritos_p,
        fe_dintel = fe_dintel, fe_dintel_kN = fe_dintel[[2, 5]] ./ kN,
        fe_dintel_kNm = fe_dintel[[3, 6]] ./ kN,
        u = u_p, u_mm = u_p .* 1e3,
        uX2_mm = u_p[gdl_p[2, 1]] * 1e3, phi2_mrad = u_p[gdl_p[2, 3]] * 1e3,
        reacciones_kN = (R1 = r_p[gdl_p[1, 1:2]] ./ kN, M1_kNm = r_p[gdl_p[1, 3]] / kN,
                         R4 = r_p[gdl_p[4, 1:2]] ./ kN),
        esfuerzos = [merge(esfuerzos_nodo(esf_p[e]), (x = esf_p[e].x, M_kNm_puntos = esf_p[e].M ./ kN)) for e in 1:3],
        M_max_dintel_kNm = M_max_d / kN, x_M_max_dintel = x_V0,
        M_centro_dintel_kNm = esf_p[3].M[11] / kN,     # x̄ = 3 m (punto 11 de 21): no es el máximo
        condicion = κ_p, amplificacion_hermite = amp_p,
    ),
    e04 = (
        clase = "SIN/IDE: costilla sintética con dos brazos de B-22 (datos de la verificación de ADR-012); E NOR; resultados NUM. No es la geometría del colector real (geometria_colector, N3)",
        aviso = "Secuencia de modelos docentes idealizados; no es un cálculo industrial certificado ni reproduce planos constructivos no disponibles.",
        L = L, alpha_grados = rad2deg(α), P = P, E = E, E_GPa = E / 1e9, A = A, I = I,
        A_cm2 = A * 1e4, I_cm4 = I * 1e8,
        coord = filas(e04.coord), conect = filas(e04.conect),
        n_gdl = 15, n_libres = length(e04.diag.libres),
        gdl_phi_nudo4 = gdl[4, 3],
        # Error típico (diagnóstico): numerar por componentes (todos los u_X, después
        # los u_Y y los φ) en lugar de nodo a nodo: φ del nudo 4 sería 2·5 + 4.
        gdl_phi_nudo4_por_componentes = 2 * 5 + 4,
        u = e04.u, u_mm = e04.u .* 1e3,
        punta = (uX_mm = u3[1] * 1e3, uY_mm = u3[2] * 1e3, phi_mrad = u3[3] * 1e3),
        flecha_normal_mm = δ_num * 1e3, flecha_normal_ana_mm = δ_ana * 1e3,
        acortamiento_um = -a_num * 1e6,
        M_emp_der_kNm = M_der / kN, M_emp_izq_kNm = M_izq / kN, M_emp_ana_kNm = M_emp_ana / kN,
        N1_kN = e04.esf[1].N[1] / kN, N2_kN = e04.esf[2].N[1] / kN,
        V1_kN = e04.esf[1].V[1] / kN, V2_kN = e04.esf[2].V[1] / kN,
        M_mitad_der_kNm = e04.esf[2].M[1] / kN,
        esfuerzos = [esfuerzos_nodo(e04.esf[e]) for e in 1:4],
        reacciones = (RX_kN = RX_e, RY_kN = RY_e / kN, M_kNm = Mφ_e),
        U = U_e04, U_ana = 2U_brazo,
        condicion = κ_e04, amplificacion_hermite = amp_e04,
        muelle = (kphi = kφ_sin, kphi_kNm_rad = kφ_sin / kN, phiO = φO_k),
        error_transformacion = (
            RY_kN = RY_mal / kN, RX_kN = RX_mal,
            punta_der_mm = anular_vec(u_mal[gdl[3, 1:2]], abs(δ_ana)) .* 1e3,   # u_X nulo por construcción
            M_reaccion_kNm = Mφ_mal / kN,
        ),
        mecanismo = (
            n_libres = length(d0.libres), rango = d0.rango, deficit = length(d0.libres) - d0.rango,
            momento_carga = Mcarga0,
            modo = modo_canonico(d0.modos[:, 1]),
            tipo = string(id0.tipo), nudo_centro = id0.nudo_centro,
            mensaje = e04_0.mensaje,
        ),
        orientacion = (
            theta_grados = rad2deg(θ30),
            coord = filas(e04_t.coord),
            M_g_kNm = Mg_t / kN, mg_kN = mg / kN, d_G = d_G,
            M_reaccion_kNm = Mφ_t / kN, M_reaccion_ana_kNm = Mφ_t_ana / kN,
            punta_der_mm = e04_t.u[gdl[3, 1:2]] .* 1e3, punta_izq_mm = e04_t.u[gdl[5, 1:2]] .* 1e3,
            M_emp_der_kNm = e04_t.esf[1].M[1] / kN, M_emp_izq_kNm = e04_t.esf[3].M[1] / kN,
            phiO_muelle_mrad = φO_tk * 1e3,
        ),
    ),
    contraste_calfem = (
        estado = "preliminar (borrador-ia) hasta que Núcleo cierre N2d",
        version = "calfem-python 3.6.16",
        b07 = (
            fuente = "data/externos/calfem/b07.json",
            celosia = "u, N y reacciones de exs_bar2: diferencia relativa en norma infinito ≤ rtol_resolucion(κ)",
            portico = "u de exs_beam2 ≤ rtol_resolucion(κ); N, V y M en 21 puntos por elemento ≤ rtol_resolucion(κ)·amplificación de Hermite",
            superado = true,
        ),
        b24 = (
            fuente = "data/externos/calfem/b24.json (brazo_b22, 4 elementos)",
            condicion_modelo_externo = κ_b24,
            tolerancia_u = "rtol_resolucion(max(κ_e04, κ_b24))",
            e04 = "brazo derecho de E04: u en O, L/2 y la punta ≤ rtol_resolucion(κ); N, V y M en los extremos de los tramos ≤ rtol_resolucion(κ)·amplificación de Hermite",
            superado = true,
        ),
        tolerancia = "rtol_resolucion(κ) = 10κ·eps + 50·eps, con κ el número de condición escalado guardado en cada modelo (celosia.condicion, portico.condicion, e04.condicion)",
    ),
    verificacion = (
        celosia = "K_LL a mano y regla de Cramer; equilibrio global (fuerzas y momentos) y del nudo 3 con los axiles; energía ½uᵀf = ΣN²L/(2EA)",
        portico = "equilibrio global de fuerzas y momentos; M = 0 en la articulación; equilibrio de momentos del nudo 2; dM/dx̄ = −V; máximo del dintel donde V = 0",
        e04 = "flecha normal, acortamiento, M, N y V del brazo frente a la solución analítica de B-22; simetría; equilibrio global; energía integrada a mano; muelle con carga simétrica (φ_O = 0); mecanismo con k_φ = 0 (giro alrededor de O); orientación θ: M_g = Σ X_i(−P) de las cargas respecto de O, reacción −M_g con el giro impedido y φ_O = M_g/k_φ con muelle; error de transformación: sin T, ΣF se cumple pero el momento de reacción en O no es nulo",
        tolerancias = "rtol_resolucion(κ) (10κ·eps + 50 eps) en desplazamientos; ×amplificación de Hermite en M y V; equilibrio global con 1e-9 relativo a la carga",
    ),
)

destino = escribir_referencia(joinpath(RAIZ, "data", "referencia", "f04.json"), documento;
                              generador = @__FILE__, fecha = FECHA, raiz = RAIZ,
                              condicion = condicion, entradas = [CALFEM_B07, CALFEM_B24])
println("escrito ", relpath(destino, RAIZ), " (κ declarado = ", round(condicion; sigdigits = 3), ")")
