"""
    FIM

Biblioteca docente del Bloque III de Fundamentos de Ingeniería Mecánica
(Universidad de Córdoba): del sólido deformable al Método de los Elementos
Finitos.

- **Inspiración metodológica:** CALFEM (Lund University), leído como
  documentación (ADR-001). No se copia código: cada función se implementa
  desde su formulación y la correspondencia de nombres está en ADR-011.
- **Unidades:** SI coherente (N, m, Pa, rad; N·m para momentos y J para
  energías). Ninguna función convierte unidades.
- **Signos:** ADR-010 (N > 0 a tracción; M > 0 si tracciona la fibra
  inferior; V > 0 según +ȳ en la cara de normal +x̄; dM/dx̄ = −V).
- **Sistemas de referencia:** ADR-012 (global físico, computacional 2D
  X₂D = −z, Y₂D = y, y local de barra).
- **Dependencias:** solo la biblioteca estándar de Julia.

Estado: `borrador-ia`, pendiente de revisión del profesorado.
"""
module FIM

include("referencia.jl")
include("tensiones.jl")
include("elementos.jl")
include("topologia.jl")
include("resolucion.jl")
include("esfuerzos.jl")
include("verificacion.jl")
include("integracion.jl")
include("sistemas.jl")
include("secciones.jl")
include("colector.jl")

# Referencias JSON (ADR-002)
export escribir_referencia, leer_referencia, diferencias_referencia, CONVENCIONES
# Elementos (ADR-011)
export geometria_barra2d, transformacion_barra2d, transformacion_viga2d,
       rigidez_local_barra2d, rigidez_local_viga2d, rigidez_barra2d, rigidez_viga2d,
       rigidez_muelle, fuerza_muelle,
       cargas_nodales_equivalentes_barra2d, cargas_nodales_equivalentes_viga2d,
       gravedad_local
# Topología, ensamblaje y extracción
export numerar_gdl, gdl_elemento, coordenadas_elemento, ensamblar!, extraer_desplazamientos
# Resolución
export resolver, diagnosticar_rigidez, identificar_modo, MecanismoError
# Esfuerzos (ADR-010)
export esfuerzos_barra2d, esfuerzos_viga2d
# Verificación
export concuerda, cota_residuo, rtol_resolucion, pendiente_convergencia
# Integración numérica y funciones de forma (N4; contrato-n4.md)
export puntos_gauss_legendre, integrar_gauss, funciones_forma_barra, derivadas_forma_barra,
       funciones_forma_hermite, curvatura_forma_hermite,
       rigidez_local_barra2d_integrada, rigidez_local_viga2d_integrada, energia_deformacion
# Sistemas de referencia (ADR-012)
export coordenadas_2d, coordenadas_fisicas, desplazamientos_2d, desplazamientos_fisicos
# Secciones, masas y geometría del colector (N3; especificación §3–§5)
export CLASES_DATO, propiedades_seccion, centroide_geometrico, centro_gravedad, par_gravitatorio,
       longitud_arco_parabola, geometria_colector

# Tensiones, deformaciones y constitutivas (F01, N1b; ADR-011)
export es_tensor_simetrico, vector_unitario, vector_tension, componentes_plano,
       matriz_rotacion_ejes, es_ortogonal, rotar_tensor,
       principales, principales_cubica, invariantes, esferico_desviador,
       circulos_mohr, tau_max,
       tensor_deformaciones, tensor_giro, alargamiento_unitario,
       distorsion_angular, deformacion_volumetrica, deformaciones_roseta_rectangular,
       comprobar_elasticas, constantes_lame, modulo_cortante,
       modulo_volumetrico, modulos_desde_lame,
       tension_desde_deformacion, deformacion_desde_tension,
       matriz_constitutiva, voigt_deformacion, voigt_tension,
       deformacion_z_tension_plana, tension_z_deformacion_plana,
       tensor_estado_plano, densidad_energia

end # module FIM
