# Genera data/referencia/d09.json: ficha D-09, perfiles IPE (dimensiones
# nominales) y sus propiedades calculadas con FIM.jl (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_d09.jl
#
# Decisión del profesor (2026-11-28): SOLO DIMENSIONES. Se registran h, b,
# t_w, t_f y r de seis IPE como datos de entrada (clase NOR). No se versiona
# el catálogo ni sus tablas de propiedades: las propiedades las calcula
# FIM.jl, en dos modelos (sección idealizada de tres rectángulos y sección
# con acuerdos interiores). El contraste con las propiedades nominales del
# catálogo se hace en local y no se publica.
#
# Uso en el modelo: estos perfiles son una HIPÓTESIS de diseño o de estudio
# paramétrico (clase HIP para la elección), no la sección real documentada
# del colector.

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

# ---------------------------------------------------------------------------
# Datos de entrada (NOR): dimensiones nominales en mm
# ---------------------------------------------------------------------------
const FUENTE = (
    editor = "ArcelorMittal Commercial Sections S.A.",
    documento = "Programme de Vente / Sales Programme / Verkaufsprogramm — Sections and Merchant Bars",
    edicion = "2026-V3 (según la página de catálogos; el campo Title de los metadatos del PDF dice «Sales programme 2023-4»)",
    url = "https://sections.arcelormittal.com/repo/Sections/Sections_MB_ArcelorMittal_FR_EN_DE_V2026-3.pdf",
    pagina_indice = "https://sections.arcelormittal.com/products_and_solutions/Product_catalogues/EN",
    consulta = "2026-11-28",
    norma_dimensiones = "EN 10365:2017, según indica el propio catálogo para los IPE. Existe EN 10365:2026, que la sustituye; no se ha consultado y queda pendiente comprobar que las dimensiones de estos IPE no cambian",
    norma_tolerancias = "EN 10034:1993, según el catálogo",
    derechos = "Dimensiones nominales normalizadas citadas como datos técnicos, con atribución. No se reproduce ni se versiona el catálogo ni sus tablas de propiedades (sin licencia abierta; términos de uso del sitio). Que un dato normativo sea accesible no significa que sea libre",
    registro = "D-09 en planificacion/fuentes-historia-datos.md y RT-01 en planificacion/procedencia.md (alta de la coordinadora, PR #39)")

#  denominación  h      b      t_w   t_f    r      (mm)
const IPE = [("IPE 120", 120.0, 64.0, 4.4, 6.3, 7.0),
             ("IPE 160", 160.0, 82.0, 5.0, 7.4, 9.0),
             ("IPE 200", 200.0, 100.0, 5.6, 8.5, 12.0),
             ("IPE 240", 240.0, 120.0, 6.2, 9.8, 15.0),
             ("IPE 270", 270.0, 135.0, 6.6, 10.2, 15.0),
             ("IPE 300", 300.0, 150.0, 7.1, 10.7, 15.0)]

# Material (NOR: CTE DB SE-A, apartado 4.2; D-07; especificación §5).
const E = 210e9
const RHO = 7850.0

const mm = 1e-3

function propiedades(nombre, h, b, tw, tf, r)
    texto = "D-09: $nombre, dimensiones nominales ($(FUENTE.norma_dimensiones[1:13]))"
    p(rr) = propiedades_seccion(:doble_t; h = h * mm, b = b * mm, tw = tw * mm, tf = tf * mm, r = rr * mm,
                                clase = "NOR", fuente = texto, rho = RHO)
    bloque(q) = (modelo = q.modelo, A = q.A, I_y = q.I, I_z = q.I_z, W_el_y = q.W_el, W_el_z = q.W_z,
                 masa_lineal = q.masa_lineal, EI_y = E * q.I, EI_z = E * q.I_z, EA = E * q.A,
                 I_t = q.I_t, metodo_I_t = q.metodo_I_t)
    tres, acu = p(0.0), p(r)
    return (denominacion = nombre, dimensiones_mm = (h = h, b = b, t_w = tw, t_f = tf, r = r),
            tres_rectangulos = bloque(tres), con_acuerdos = bloque(acu),
            efecto_acuerdos = (A = acu.A / tres.A - 1, I_y = acu.I / tres.I - 1, I_z = acu.I_z / tres.I_z - 1)),
           (tres, acu)
end

resultados = [propiedades(x...) for x in IPE]
perfiles = [first(r) for r in resultados]

# Comprobaciones de coherencia (las mismas que los tests; aquí para el JSON).
comprobaciones = NamedTuple[]
for (x, (tres, acu)) in zip(IPE, last.(resultados))
    for q in (tres, acu)
        push!(comprobaciones, (nombre = "$(x[1]), $(q.modelo): masa lineal = ρA, W_el = 2I/h, W_z = 2I_z/b, y_G = h/2",
                               cumple = q.masa_lineal == RHO * q.A && isapprox(q.W_el, 2q.I / q.h; rtol = 4eps()) &&
                                        isapprox(q.W_z, 2q.I_z / q.b; rtol = 4eps()) &&
                                        isapprox(q.y_G, q.h / 2; rtol = 100eps())))
    end
    push!(comprobaciones, (nombre = "$(x[1]): los acuerdos aumentan A, I_y e I_z",
                           cumple = acu.A > tres.A && acu.I > tres.I && acu.I_z > tres.I_z))
end
all(c.cumple for c in comprobaciones) || error("D-09: comprobaciones de coherencia no superadas")

datos = (
    ficha = "D-09",
    titulo = "Perfiles IPE: dimensiones nominales y propiedades calculadas con FIM.jl",
    aviso = "Hipótesis de diseño o de estudio paramétrico: estos perfiles no son la sección real documentada del colector.",
    clases_de_dato = (dimensiones = "NOR (dimensiones nominales normalizadas, leídas en el catálogo del fabricante)",
                      eleccion_del_perfil = "HIP", material = "NOR (E y ρ: CTE DB SE-A 4.2, D-07)",
                      propiedades = "NUM (calculadas con FIM.jl a partir de las dimensiones)"),
    fuente = FUENTE,
    material = (E = E, rho = RHO),
    modelos = (tres_rectangulos = "Sección idealizada: dos alas b × t_f y alma t_w × (h − 2t_f), sin acuerdos",
               con_acuerdos = "Añade las cuatro enjutas de radio r entre alma y alas (alas de espesor constante); geometría exacta de la sección nominal",
               catalogo = "Propiedades nominales del catálogo: solo contraste local, no se publican"),
    aproximaciones = (I_t = "Suma de los tres rectángulos con la serie de Saint-Venant, sin la contribución de las uniones alma–ala ni de los acuerdos: cota inferior rigurosa (la función de Prandtl de cada rectángulo, extendida con cero, es admisible; principio de la energía complementaria), del orden de un 23–32 % por debajo de los valores nominales de catálogo en estos seis IPE (contraste local); sirve como orden de magnitud (k_φ ≈ GJ/ℓ se da como dato, especificación §7)",
                      acuerdos = "El efecto de r se da en `efecto_acuerdos` (aumento relativo de A, I_y e I_z respecto de la sección de tres rectángulos)",
                      catalogo = "No se exige coincidencia exacta con el catálogo: las propiedades nominales publicadas están redondeadas a 3–4 cifras"),
    hipotesis = ["sección prismática y homogénea", "dimensiones nominales, sin tolerancias de laminación (EN 10034)",
                 "flexión en el plano del modelo respecto del eje fuerte (alma en el plano)", "material elástico lineal"],
    interactivo = (uso = "Elegir un IPE, dibujar su geometría con dimensiones_mm y comparar A, I_y, I_z y EI_y entre perfiles y entre modelos",
                   unidades_dibujo = "mm", origen_dibujo = "centro de la fibra inferior; y hacia arriba, z hacia la izquierda (ADR-010)"),
    unidades = (dimensiones_mm = "mm", A = "m²", I_y = "m⁴", I_z = "m⁴", W_el_y = "m³", W_el_z = "m³", masa_lineal = "kg/m",
                EI_y = "N·m²", EI_z = "N·m²", EA = "N", I_t = "m⁴", E = "Pa", rho = "kg/m³", efecto_acuerdos = "adimensional"),
    perfiles = perfiles,
    comprobaciones = comprobaciones)

destino = escribir_referencia(joinpath(RAIZ, "data", "referencia", "d09.json"), datos;
                              generador = @__FILE__, fecha = FECHA, raiz = RAIZ, condicion = 1.0)
println("escrito ", relpath(destino, RAIZ))
