# Sistemas de referencia de ADR-012: global físico (x, y, z) y
# computacional 2D (X₂D, Y₂D, φ).
#
# - Global físico: x es el eje de seguimiento (hacia el lector en la
#   sección), y vertical hacia arriba, z hacia la izquierda; triedro
#   dextrógiro; gravedad (0, −g, 0). La estructura transversal está en el
#   plano y–z.
# - Computacional 2D: X₂D = −z, Y₂D = y; φ = θ_x (giro alrededor de +x,
#   antihorario en el dibujo). X₂D × Y₂D = +x, así que el sistema 2D es
#   dextrógiro y un giro θ alrededor de +x es un giro antihorario θ en el
#   plano X₂D–Y₂D. Gravedad (0, −g).
# - Desplazamientos: u_X = −u_z, u_Y = u_y, φ = θ_x. Las fuerzas y los
#   momentos nodales se transforman con las mismas funciones:
#   (F_X, F_Y, M) = (−F_z, F_y, M_x).
# - Fuera del modelo 2D quedan u_x (desplazamiento según el eje de
#   seguimiento) y los giros θ_y y θ_z: el modelo plano los supone nulos o
#   no los calcula.

"""
    coordenadas_2d(y, z) -> (X, Y)

Coordenadas en el sistema computacional 2D de un punto de la sección
(plano y–z del sistema global físico), en m: X₂D = −z, Y₂D = y (ADR-012).
"""
coordenadas_2d(y::Real, z::Real) = (-Float64(z), Float64(y))

"""
    coordenadas_fisicas(X, Y) -> (y, z)

Inversa de [`coordenadas_2d`](@ref): y = Y₂D, z = −X₂D (m).
"""
coordenadas_fisicas(X::Real, Y::Real) = (Float64(Y), -Float64(X))

"""
    desplazamientos_2d(u_y, u_z, theta_x) -> (u_X, u_Y, phi)

Desplazamientos y giro de un nudo del sistema global físico al
computacional 2D: u_X = −u_z, u_Y = u_y [m], φ = θ_x [rad] (ADR-012). Sirve
igual para fuerzas y momentos nodales: (F_y, F_z, M_x) ↦ (−F_z, F_y, M_x)
[N, N·m]. u_x, θ_y y θ_z quedan fuera del modelo plano.
"""
desplazamientos_2d(u_y::Real, u_z::Real, theta_x::Real) = (-Float64(u_z), Float64(u_y), Float64(theta_x))

"""
    desplazamientos_fisicos(u_X, u_Y, phi) -> (u_y, u_z, theta_x)

Inversa de [`desplazamientos_2d`](@ref): u_y = u_Y, u_z = −u_X [m],
θ_x = φ [rad]. Las fuerzas y momentos nodales se transforman igual (N y
N·m).
"""
desplazamientos_fisicos(u_X::Real, u_Y::Real, phi::Real) = (Float64(u_Y), -Float64(u_X), Float64(phi))
