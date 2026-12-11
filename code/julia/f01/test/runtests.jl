# Tests de la SOLUCIÓN de la práctica E01 de F01 (los ejecuta la CI):
#   julia code/julia/f01/test/runtests.jl
# El alumnado comprueba su plantilla con code/julia/f01/comprobar.jl.
include(joinpath(@__DIR__, "..", "solucion", "practica_e01.jl"))
include(joinpath(@__DIR__, "..", "pruebas_e01.jl"))
probar_e01()
