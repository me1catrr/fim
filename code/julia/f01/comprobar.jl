# Comprueba TU práctica E01 (practica_e01.jl) con los tests independientes:
#   julia code/julia/f01/comprobar.jl
# Primero dice qué funciones faltan por completar; cuando no falta ninguna,
# ejecuta todos los tests.
include(joinpath(@__DIR__, "practica_e01.jl"))
include(joinpath(@__DIR__, "pruebas_e01.jl"))

const ENSAYOS = [
    "roseta_a_voigt" => () -> roseta_a_voigt(5e-4, 3e-4, -2e-4),
    "matriz_D_tension_plana" => () -> matriz_D_tension_plana(210e9, 0.3),
    "tensiones_plano" => () -> tensiones_plano([1.0 0 0; 0 1 0; 0 0 1], [1.0, 2.0, 3.0]),
    "deformacion_z" => () -> deformacion_z([1e-4, 1e-4, 0.0], 0.3),
    "principales_tension_plana" => () -> principales_tension_plana([1e6, 2e6, 3e5]),
    "tau_max" => () -> tau_max((3.0, 1.0, 0.0)),
    "densidad_energia_plano" => () -> densidad_energia_plano([1.0, 1.0, 1.0], [1.0, 1.0, 1.0]),
]

pendiente(f) = try
    f(); false
catch e
    e isa ErrorException && startswith(e.msg, "Por completar")
end

faltan = [nombre for (nombre, f) in ENSAYOS if pendiente(f)]
if isempty(faltan)
    probar_e01()
else
    println("Te faltan ", length(faltan), " de ", length(ENSAYOS), " funciones por completar en practica_e01.jl:")
    foreach(n -> println("  · ", n), faltan)
    println("Complétalas y vuelve a ejecutar este fichero: entonces se pasarán los tests independientes.")
end
