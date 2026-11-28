# =============================================================================
# Tests de F00 (científicos, separados de los de infraestructura).
#
#   julia code/julia/f00/test/runtests.jl
#
# Cubren primer_ejercicio.jl y diagnostico.jl, y contrastan con soluciones
# manuales los valores publicados en data/referencia/f00.json (lo genera
# code/julia/referencia/generar_f00.jl con FIM.jl; su reproducibilidad la
# vigila code/julia/FIM.jl/scripts/comprobar_referencias.jl). Solo stdlib
# (Test, LinearAlgebra), Julia ≥ 1.10: el alumnado escribe este código sin
# FIM.jl.
#
# Tolerancias (todas las comparaciones en coma flotante usan una de estas):
#   - RTOL = 1e3·eps() ≈ 2e-13, relativa. Los sistemas son 2 × 2 y bien
#     condicionados (cond₂ = 3 en el nudo y ≈ 5,8 en los muelles) y las
#     fórmulas tienen muy pocas operaciones: el error esperado es de unas
#     pocas eps(), y se deja una holgura de tres órdenes. Se usa también al
#     contrastar el JSON, que guarda los Float64 sin redondear.
#   - Residuos y cantidades que deben anularse: atol = RTOL·(magnitud de
#     referencia), es decir, |P| para el equilibrio del nudo, σx² para el
#     producto de tensiones principales y σx para σ₂ = 0.
#   - Igualdades exactas (==) solo donde no hay redondeo: el caso límite
#     E → ∞, la simetría de |M| y los valores tecleados frente al JSON.
# =============================================================================

using Test
using LinearAlgebra

const DIR = normpath(joinpath(@__DIR__, ".."))
const RAIZ = normpath(joinpath(DIR, "..", "..", ".."))
include(joinpath(DIR, "primer_ejercicio.jl"))
include(joinpath(DIR, "diagnostico.jl"))

# Lectura mínima del JSON de referencia sin dependencias (el alumnado no usa
# FIM.jl): `valor_json("a.b.c")` baja por los objetos "a" y "b" y devuelve el
# número de la clave "c".
const JSON_F00 = read(joinpath(RAIZ, "data", "referencia", "f00.json"), String)
function objeto_json(texto, clave)
    m = match(Regex("\"" * clave * "\": \\{"), texto)
    m === nothing && error("no existe el objeto $clave en f00.json")
    i = m.offset + length(m.match) - 1          # posición de la llave «{»
    nivel = 0
    for k in i:lastindex(texto)
        c = texto[k]
        nivel += c == '{' ? 1 : c == '}' ? -1 : 0
        nivel == 0 && return texto[i:k]
    end
    error("objeto $clave sin cerrar")
end
function valor_json(ruta)
    partes = split(ruta, ".")
    texto = JSON_F00
    for p in partes[1:end-1]
        texto = objeto_json(texto, p)
    end
    m = match(Regex("\"" * partes[end] * "\": (-?[0-9.eE+-]+)"), texto)
    m === nothing && error("no existe la clave $ruta en f00.json")
    return parse(Float64, m[1])
end

const RTOL = 1e3 * eps()

@testset "F00" begin

@testset "primer_ejercicio.jl · nudo de dos barras" begin
    d = datos_primer_ejercicio()
    N = esfuerzos_nudo(d.C, [d.A, d.B], d.fuerza)

    # Solución manual independiente: tirante a α sobre la horizontal.
    #   ΣF_Y: N2 sen α − P = 0  →  N2 = P / sen α  (tracción)
    #   ΣF_X: −N1 − N2 cos α = 0 →  N1 = −P / tan α (compresión)
    α = atan(d.h, d.L)
    @test isapprox(N[2], d.P / sin(α); rtol = RTOL)
    @test isapprox(N[1], -d.P / tan(α); rtol = RTOL)

    # Signos (ADR-010): tirante traccionado, brazo comprimido.
    @test N[2] > 0
    @test N[1] < 0

    # Equilibrio del nudo con la geometría inicial.
    @test norm(residuo_equilibrio(d.C, [d.A, d.B], d.fuerza, N)) ≤ RTOL * d.P

    # Linealidad: duplicar la carga duplica los axiles.
    @test isapprox(esfuerzos_nudo(d.C, [d.A, d.B], 2 .* d.fuerza), 2 .* N; rtol = RTOL)

    # Simetría especular respecto al eje X: el tirante por debajo y la carga hacia
    # arriba dan los mismos axiles.
    Bsim = [d.B[1], -d.B[2]]
    @test isapprox(esfuerzos_nudo(d.C, [d.A, Bsim], -d.fuerza), N; rtol = RTOL)

    # Tensión del tirante.
    @test isapprox(tension_normal(N[2], d.area_tirante), d.P / sin(α) / d.area_tirante; rtol = RTOL)

    # Mecanismo: barras colineales → error razonado, no un resultado absurdo.
    err = try
        esfuerzos_nudo(d.C, [d.A, [2d.L, 0.0]], d.fuerza); nothing
    catch e
        e
    end
    @test err isa ArgumentError
    @test occursin("mecanismo", err.msg)

    # Caso del texto (apartado 4.2): anclaje del tirante en la recta del brazo,
    # h = 0, es decir, B = A. Las dos barras coinciden: mecanismo.
    err0 = try
        esfuerzos_nudo(d.C, [d.A, copy(d.A)], d.fuerza); nothing
    catch e
        e
    end
    @test err0 isa ArgumentError
    @test occursin("mecanismo", err0.msg)

    # Entradas inválidas.
    @test_throws ArgumentError vector_unitario([1.0, 1.0], [1.0, 1.0])
    @test_throws ArgumentError esfuerzos_nudo(d.C, [d.A], d.fuerza)
end

@testset "diagnostico.jl · problemas de ERM-I y álgebra" begin
    # Ménsula: M(0) = −P L (tracciona la fibra superior, ADR-010).
    @test isapprox(momento_empotramiento_mensula(1.5, 4.0e3), -6.0e3; rtol = RTOL)
    # Biapoyada con carga centrada: P L / 4 > 0.
    @test isapprox(momento_maximo_biapoyada(3.0, 8.0e3), 6.0e3; rtol = RTOL)
    # Barra: σ = N/A y ΔL = N L/(E A), con el caso límite E → ∞ ⇒ ΔL → 0.
    @test isapprox(tension_normal(20e3, 400e-6), 50e6; rtol = RTOL)
    @test isapprox(alargamiento_barra(20e3, 2.0, 200e9, 400e-6), 0.5e-3; rtol = RTOL)
    @test alargamiento_barra(20e3, 2.0, Inf, 400e-6) == 0.0
    # Flexión: σmax = 6 M / (b h²), comprobado con el módulo resistente.
    @test isapprox(tension_maxima_rectangular(2.0e3, 0.05, 0.10), 6 * 2.0e3 / (0.05 * 0.10^2); rtol = RTOL)
    @test tension_maxima_rectangular(-2.0e3, 0.05, 0.10) == tension_maxima_rectangular(2.0e3, 0.05, 0.10)
    # Muelles en serie: u2 = F (1/k1 + 1/k2), u1 = F/k1 (flexibilidades en serie).
    u = muelles_en_serie(2.0e6, 1.0e6, 3.0e3)
    @test isapprox(u[1], 3.0e3 / 2.0e6; rtol = RTOL)
    @test isapprox(u[2], 3.0e3 * (1 / 2.0e6 + 1 / 1.0e6); rtol = RTOL)
    # Mohr: invariantes σ1 + σ2 = σx + σy y σ1 σ2 = σx σy − τ².
    m = tensiones_principales_planas(80e6, 20e6, 40e6)
    @test isapprox(m.σ1 + m.σ2, 100e6; rtol = RTOL)
    @test isapprox(m.σ1 * m.σ2, 80e6 * 20e6 - 40e6^2; atol = RTOL * 80e6^2)
    @test m.σ1 ≥ m.σ2
end

@testset "data/referencia/f00.json · contraste completo" begin
    # Cada valor publicado se contrasta con una solución manual escrita aquí,
    # independiente de las funciones del capítulo.
    v = valor_json
    # Diagnóstico
    @test v("diagnostico.mensula.L_m") == 1.5 && v("diagnostico.mensula.P_kN") == 4.0
    @test isapprox(v("diagnostico.mensula.R_kN"), 4.0; rtol = RTOL)
    @test isapprox(v("diagnostico.mensula.M_empotramiento_kNm"), -1.5 * 4.0; rtol = RTOL)
    @test v("diagnostico.barra.N_kN") == 20 && v("diagnostico.barra.A_mm2") == 400
    @test v("diagnostico.barra.L_m") == 2 && v("diagnostico.barra.E_GPa") == 200
    @test isapprox(v("diagnostico.barra.sigma_MPa"), 20e3 / 400; rtol = RTOL)            # N/mm² = MPa
    @test isapprox(v("diagnostico.barra.alargamiento_mm"), 20e3 * 2000 / (200e3 * 400); rtol = RTOL)  # N·mm/(N/mm²·mm²)
    @test v("diagnostico.flexion.b_mm") == 50 && v("diagnostico.flexion.h_mm") == 100 && v("diagnostico.flexion.M_kNm") == 2
    @test isapprox(v("diagnostico.flexion.sigma_max_MPa"), 6 * 2e6 / (50 * 100^2); rtol = RTOL) # N·mm/mm³
    @test v("diagnostico.muelles.k1_kN_mm") == 2 && v("diagnostico.muelles.k2_kN_mm") == 1 && v("diagnostico.muelles.F_kN") == 3
    @test isapprox(v("diagnostico.muelles.u1_mm"), 3 / 2; rtol = RTOL)
    @test isapprox(v("diagnostico.muelles.u2_mm"), 3 / 2 + 3 / 1; rtol = RTOL)
    @test isapprox(v("diagnostico.muelles.F_sobre_k1_mm"), 3 / 2; rtol = RTOL)
    @test isapprox(v("diagnostico.muelles.F_sobre_k2_mm"), 3 / 1; rtol = RTOL)
    # Recuperación
    @test v("recuperacion.biapoyada.L_m") == 3 && v("recuperacion.biapoyada.P_kN") == 8
    @test isapprox(v("recuperacion.biapoyada.M_max_kNm"), 8 * 3 / 4; rtol = RTOL)
    @test v("recuperacion.mohr.sigma_x_MPa") == 80 && v("recuperacion.mohr.sigma_y_MPa") == 20 && v("recuperacion.mohr.tau_xy_MPa") == 40
    @test isapprox(v("recuperacion.mohr.centro_MPa"), 50; rtol = RTOL)
    @test isapprox(v("recuperacion.mohr.radio_MPa"), hypot(30, 40); rtol = RTOL)
    @test isapprox(v("recuperacion.mohr.sigma_1_MPa"), 100; rtol = RTOL)
    @test isapprox(v("recuperacion.mohr.sigma_2_MPa"), 0; atol = RTOL * 80)
    # Primer ejercicio
    @test v("primer_ejercicio.L_m") == 2 && v("primer_ejercicio.h_m") == 1.5
    @test v("primer_ejercicio.P_kN") == 10 && v("primer_ejercicio.A2_mm2") == 200
    α = atan(1.5, 2.0)
    @test isapprox(v("primer_ejercicio.alfa_grados"), rad2deg(α); rtol = RTOL)
    @test isapprox(v("primer_ejercicio.N2_kN"), 10 / sin(α); rtol = RTOL)
    @test isapprox(v("primer_ejercicio.N1_kN"), -10 / tan(α); rtol = RTOL)
    @test isapprox(v("primer_ejercicio.sigma2_MPa"), 10e3 / sin(α) / 200; rtol = RTOL)
end

@testset "index.qmd · relaciones escritas en el texto (H-11)" begin
    # El capítulo afirma, sin {{< num >}}, estas relaciones entre los datos;
    # si cambian los datos, este test avisa de que hay que revisar el texto.
    v = valor_json
    @test v("diagnostico.flexion.h_mm") == 2 * v("diagnostico.flexion.b_mm")      # «h = 2b» (flexión)
    @test v("primer_ejercicio.h_m") / v("primer_ejercicio.L_m") == 0.75           # «h/L = 0,75» (figura del nudo)
    @test abs(v("recuperacion.mohr.sigma_2_MPa")) ≤ RTOL * 80                      # «σ₂ resulta nula» (figura de Mohr)
end

@testset "Errores esperados de los diagnósticos" begin
    # Los diagnósticos «valor» leen estos valores del JSON (fuente=). Deben
    # corresponder al error que describen y distinguirse de la respuesta
    # correcta con holgura frente a la tolerancia del ejercicio (≤ 1 %).
    v = valor_json
    @test isapprox(v("diagnostico.muelles.F_sobre_k2_mm"), 3 / 1; rtol = RTOL)      # F/k2
    @test isapprox(v("diagnostico.muelles.F_sobre_k1_mm"), 3 / 2; rtol = RTOL)      # F/k1 = u1
    @test isapprox(v("recuperacion.biapoyada.M_PL8_kNm"), 8 * 3 / 8; rtol = RTOL)   # P L / 8
    @test isapprox(v("primer_ejercicio.N2_con_cos_kN"), 10 / cos(atan(1.5, 2.0)); rtol = RTOL)
    separado(a, b) = abs(a - b) > 0.05 * abs(b)
    @test separado(v("diagnostico.muelles.F_sobre_k2_mm"), v("diagnostico.muelles.u2_mm"))
    @test separado(v("diagnostico.muelles.F_sobre_k1_mm"), v("diagnostico.muelles.u2_mm"))
    @test separado(v("recuperacion.biapoyada.M_PL8_kNm"), v("recuperacion.biapoyada.M_max_kNm"))
    @test separado(v("primer_ejercicio.N2_con_cos_kN"), v("primer_ejercicio.N2_kN"))
    # Ningún diagnóstico del capítulo teclea valores (ADR-002).
    qmd = read(joinpath(RAIZ, "chapters", "f00-preparacion", "index.qmd"), String)
    @test !occursin(r"caso=\"valor\" valor=", qmd)
end

end
