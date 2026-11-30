# Tests de FIM.jl.
#
#   julia --project=code/julia/FIM.jl -e 'using Pkg; Pkg.test()'
#
# Cada fichero agrupa los tests de un componente. Los tests científicos
# contrastan con soluciones analíticas implementadas aparte del motor.

using FIM
using Test

@testset "FIM.jl" begin
    include("test_referencia.jl")
    include("test_tensiones.jl")
    include("test_tensiones_signos.jl")
    include("test_elementos.jl")
    include("test_resolucion.jl")
    include("test_esfuerzos.jl")
    include("test_b13.jl")
    include("test_benchmarks_basicos.jl")
    include("test_benchmarks_distribuidas.jl")
    include("test_benchmarks_porticos.jl")
    include("test_referencias_calfem.jl")
    include("test_colector.jl")
    include("test_integracion.jl")
end
