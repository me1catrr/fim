# Propiedades mecánicas de secciones planas (N3): área, centroide, momento
# de inercia respecto del eje de flexión del modelo plano y módulo resistente
# elástico.
#
# Eje de flexión: el modelo estructural es plano (X₂D–Y₂D, ADR-012) y flecta
# en su plano, así que el eje de flexión de la sección es perpendicular a ese
# plano (paralelo a x, el eje de seguimiento) y pasa por el centroide. Las
# dimensiones "canto" h se miden en el plano del modelo (según ȳ) y las
# "anchuras" b perpendicularmente a él. En un perfil en I con el alma en el
# plano del modelo, I es la inercia respecto del eje fuerte (I_y de los
# catálogos europeos).
#
# Cálculo: cada sección se descompone en partes elementales (rectángulos y
# enjutas de acuerdo) y se suman con el teorema de Steiner. Las fórmulas
# cerradas de analiticas/colector.jl y la integración poligonal (Green) son
# las verificaciones independientes.

"""
Códigos de las clases de dato (ADR-007 y especificación del colector §2):
documentado La Africana / otras plantas, normativo, medido, resultado
numérico, geometría idealizada, parámetro sintético e hipótesis docente.
"""
const CLASES_DATO = ("DOC-LA", "DOC-OP", "NOR", "MED", "NUM", "IDE", "SIN", "HIP")

function _clase(clase)
    clase in CLASES_DATO ||
        throw(ArgumentError("clase de dato desconocida: $clase (válidas: $(join(CLASES_DATO, ", ")))"))
    return String(clase)
end

# Parte elemental: área (con signo: negativa si es un hueco), ordenada de su
# centroide medida desde la fibra inferior y momento de inercia respecto de
# su propio eje centroidal horizontal (con el mismo signo que el área).
_rectangulo(b, h, y0) = (A = b * h, y = y0 + h / 2, I = b * h^3 / 12)

# Enjuta de un acuerdo de radio r: cuadrado r×r menos el cuarto de círculo
# centrado en la esquina opuesta. Medidas desde la cara del ala (η hacia el
# interior del perfil): área (1 − π/4) r², momento estático
# (5/6 − π/4) r³ e inercia respecto de la cara (1 − 5π/16) r⁴.
function _enjuta(r, y_cara, sentido)
    a = (1 - π / 4) * r^2
    eta = (5 / 6 - π / 4) / (1 - π / 4) * r                   # centroide desde la cara del ala
    Icara = (1 - 5π / 16) * r^4
    return (A = a, y = y_cara + sentido * eta, I = Icara - a * eta^2)
end

function _componer(partes, h)
    A = sum(p.A for p in partes)
    yG = sum(p.A * p.y for p in partes) / A
    I = sum(p.I + p.A * (p.y - yG)^2 for p in partes)
    return (A = A, y_G = yG, I = I, W_el = I / max(yG, h - yG))
end

"""
    propiedades_seccion(tipo; clase, fuente = "", rho = nothing, dimensiones...) -> NamedTuple

Propiedades de una sección para el modelo plano, en SI (m, m², m⁴, m³):

- `:rectangular` — maciza: `b` (anchura), `h` (canto);
- `:tubo_rectangular` — hueca de espesor constante `t`, **esquinas vivas**
  (geometría idealizada: no modela los radios de esquina de los tubos
  comerciales): `b`, `h`, `t`;
- `:doble_t` — perfil en I simétrico con el alma en el plano del modelo:
  `h`, `b`, `tw` (alma), `tf` (alas) y `r` (radio de acuerdo alma–ala,
  0 por defecto).

Devuelve `(tipo, A, I, y_G, W_el, h, masa_lineal, clase, fuente,
dimensiones)`: área A, momento de inercia I respecto del eje de flexión
(perpendicular al plano del modelo, por el centroide), ordenada del
centroide y_G desde la fibra inferior, módulo resistente elástico
W_el = I / máx(y_G, h − y_G) y, si se da la densidad `rho` [kg/m³], la masa
por unidad de longitud ρA [kg/m] (si no, `nothing`).

`clase` es obligatoria (ADR-007: `"NOR"` para dimensiones normalizadas de
catálogo, `"IDE"` para una geometría idealizada, `"SIN"`, `"HIP"`…) y
`fuente` describe su procedencia; la función no inventa ninguna de las dos.
"""
function propiedades_seccion(tipo::Symbol; clase, fuente::AbstractString = "", rho = nothing, dimensiones...)
    d = Dict{Symbol,Float64}()
    for (k, v) in dimensiones
        d[k] = k === :r ? Float64(v) : _positivo(String(k), v)
    end
    necesita(campos...) = for c in campos
        haskey(d, c) || throw(ArgumentError("la sección $tipo necesita la dimensión `$c`"))
    end
    sobran(validos...) = for k in keys(d)
        k in validos || throw(ArgumentError("dimensión desconocida para $tipo: `$k`"))
    end
    if tipo === :rectangular
        necesita(:b, :h); sobran(:b, :h)
        b, h = d[:b], d[:h]
        partes = [_rectangulo(b, h, 0.0)]
    elseif tipo === :tubo_rectangular
        necesita(:b, :h, :t); sobran(:b, :h, :t)
        b, h, t = d[:b], d[:h], d[:t]
        (2t < b && 2t < h) || throw(ArgumentError("tubo: el espesor t = $t debe ser menor que b/2 y h/2"))
        hueco = _rectangulo(b - 2t, h - 2t, t)
        partes = [_rectangulo(b, h, 0.0), (A = -hueco.A, y = hueco.y, I = -hueco.I)]
    elseif tipo === :doble_t
        necesita(:h, :b, :tw, :tf); sobran(:h, :b, :tw, :tf, :r)
        h, b, tw, tf = d[:h], d[:b], d[:tw], d[:tf]
        r = get(d, :r, 0.0)
        (isfinite(r) && r >= 0) || throw(ArgumentError("r debe ser finito y no negativo (recibido: $r)"))
        2tf < h || throw(ArgumentError("doble T: 2tf = $(2tf) debe ser menor que h = $h"))
        tw + 2r <= b || throw(ArgumentError("doble T: tw + 2r = $(tw + 2r) no cabe en b = $b"))
        2tf + 2r <= h || throw(ArgumentError("doble T: 2tf + 2r = $(2tf + 2r) no cabe en h = $h"))
        partes = [_rectangulo(b, tf, 0.0), _rectangulo(tw, h - 2tf, tf), _rectangulo(b, tf, h - tf)]
        if r > 0
            # Cuatro enjutas: dos sobre el ala inferior (hacia arriba) y dos bajo
            # la superior (hacia abajo).
            append!(partes, [_enjuta(r, tf, +1), _enjuta(r, tf, +1), _enjuta(r, h - tf, -1), _enjuta(r, h - tf, -1)])
        end
    else
        throw(ArgumentError("tipo de sección desconocido: $tipo (válidos: :rectangular, :tubo_rectangular, :doble_t)"))
    end
    p = _componer(partes, d[:h])
    masa = rho === nothing ? nothing : _positivo("rho", rho) * p.A
    return (tipo = tipo, A = p.A, I = p.I, y_G = p.y_G, W_el = p.W_el, h = d[:h], masa_lineal = masa,
            clase = _clase(clase), fuente = String(fuente),
            dimensiones = NamedTuple{Tuple(keys(dimensiones))}(Tuple(d[k] for k in keys(dimensiones))))
end
