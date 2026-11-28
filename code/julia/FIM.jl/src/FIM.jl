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
include("elementos.jl")
include("topologia.jl")
include("resolucion.jl")
include("esfuerzos.jl")
include("verificacion.jl")

# Referencias JSON (ADR-002)
export escribir_referencia, leer_referencia, diferencias_referencia, CONVENCIONES
# Elementos (ADR-011)
export geometria_barra2d, transformacion_barra2d, transformacion_viga2d,
       rigidez_local_barra2d, rigidez_local_viga2d, rigidez_barra2d, rigidez_viga2d
# Topología, ensamblaje y extracción
export numerar_gdl, gdl_elemento, coordenadas_elemento, ensamblar!, extraer_desplazamientos
# Resolución
export resolver, diagnosticar_rigidez, identificar_modo, MecanismoError
# Esfuerzos (ADR-010)
export esfuerzos_barra2d, esfuerzos_viga2d
# Verificación
export concuerda, cota_residuo

end # module FIM
