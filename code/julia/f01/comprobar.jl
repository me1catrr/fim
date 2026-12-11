# Comprueba TU práctica E01 (practica_e01.jl) con los tests independientes:
#   julia code/julia/f01/comprobar.jl
# Mientras haya funciones por completar, verás errores «Por completar: …».
include(joinpath(@__DIR__, "practica_e01.jl"))
include(joinpath(@__DIR__, "pruebas_e01.jl"))
probar_e01()
