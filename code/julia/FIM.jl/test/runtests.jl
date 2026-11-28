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
end
