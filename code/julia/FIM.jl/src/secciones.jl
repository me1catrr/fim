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

# Parte elemental: área (con signo: negativa si es un hueco), centroide
# (y desde la fibra inferior, z desde el eje de simetría vertical) y momentos
# de inercia respecto de sus propios ejes centroidales horizontal (Iy) y
# vertical (Iz), con el mismo signo que el área.
_rectangulo(b, h, y0, z0 = 0.0) = (A = b * h, y = y0 + h / 2, z = z0, Iy = b * h^3 / 12, Iz = h * b^3 / 12)
_hueco(p) = (A = -p.A, y = p.y, z = p.z, Iy = -p.Iy, Iz = -p.Iz)

# Enjuta de un acuerdo de radio r: cuadrado r×r menos el cuarto de círculo
# centrado en la esquina opuesta. Respecto de cada una de sus dos caras
# rectas (la del ala y la del alma; es simétrica respecto de la bisectriz):
# área (1 − π/4) r², momento estático (5/6 − π/4) r³ e inercia
# (1 − 5π/16) r⁴ (cuadrado menos cuarto de círculo, con Steiner). Se sitúa
# con la cara del ala en `y_cara` (crece hacia `sy`) y la del alma en
# z = `z_cara` (crece hacia `sz`).
function _enjuta(r, y_cara, sy, z_cara, sz)
    a = (1 - π / 4) * r^2
    c = (5 / 6 - π / 4) / (1 - π / 4) * r                     # centroide desde cada cara
    Ic = (1 - 5π / 16) * r^4 - a * c^2                        # respecto de su eje centroidal
    return (A = a, y = y_cara + sy * c, z = z_cara + sz * c, Iy = Ic, Iz = Ic)
end

function _componer(partes, h)
    A = sum(p.A for p in partes)
    yG = sum(p.A * p.y for p in partes) / A
    zG = sum(p.A * p.z for p in partes) / A
    I = sum(p.Iy + p.A * (p.y - yG)^2 for p in partes)
    Iz = sum(p.Iz + p.A * (p.z - zG)^2 for p in partes)
    return (A = A, y_G = yG, z_G = zG, I = I, I_z = Iz, W_sup = I / (h - yG), W_inf = I / yG)
end

# Constante de torsión de Saint-Venant de un rectángulo de lados a ≥ c
# (serie exacta): a c³/3 · [1 − (192/π⁵)(c/a) Σ_{n impar} tanh(nπa/(2c))/n⁵].
function _torsion_rectangulo(a, c)
    a, c = max(a, c), min(a, c)
    suma = 0.0
    for n in 1:2:4001                                         # resto < 10⁻¹⁵ relativo
        suma += tanh(n * π * a / (2c)) / n^5
    end
    return a * c^3 / 3 * (1 - 192 / π^5 * (c / a) * suma)
end

"""
    propiedades_seccion(tipo; clase, fuente = "", rho = nothing, dimensiones...) -> NamedTuple

Propiedades de una sección para el modelo plano, en SI (m, m², m⁴, m³):

- `:rectangular` — maciza: `b` (anchura), `h` (canto);
- `:tubo_rectangular` — hueca de espesor constante `t`, **esquinas vivas**
  (geometría idealizada: no modela los radios de esquina de los tubos
  comerciales): `b`, `h`, `t`;
- `:doble_t` — perfil en I simétrico con el alma en el plano del modelo:
  `h`, `b`, `tw` (alma), `tf` (alas) y `r` (radio de acuerdo alma–ala).
  Con `r = 0` (por defecto) es la **sección idealizada de tres
  rectángulos**; con `r > 0` añade las cuatro enjutas de los acuerdos
  interiores (alas de espesor constante, como los IPE).

Devuelve un NamedTuple con:

- `A` [m²] y la masa lineal `masa_lineal` = ρA [kg/m] si se da `rho`
  [kg/m³] (si no, `nothing`);
- `I` [m⁴]: inercia respecto del eje de flexión del modelo plano
  (perpendicular a su plano, por el centroide; eje fuerte e I_y de los
  catálogos en un IPE) e `I_z`: respecto del eje vertical de la sección
  (eje débil, flexión fuera del plano del modelo);
- `y_G` [m]: ordenada del centroide desde la fibra inferior; `W_sup`,
  `W_inf` [m³]: módulos resistentes elásticos de las fibras superior e
  inferior (iguales si la sección es simétrica) y `W_el` = mín(W_sup, W_inf);
  `W_z` = 2 I_z / b;
- `I_t` [m⁴]: constante de torsión **aproximada** y `metodo_I_t`:
  rectángulo, serie exacta de Saint-Venant; tubo, fórmula de Bredt de pared
  delgada, 4A_m²t/p_m; doble T, suma de los tres rectángulos (Saint-Venant)
  **sin** la contribución de las uniones ni de los acuerdos. En la doble T
  es una **cota inferior rigurosa**: la función de Prandtl de cada
  rectángulo, extendida con cero al resto, es admisible en la sección
  (nula en su contorno), y el principio de la energía complementaria da
  I_t ≥ la suma. No es el valor de catálogo (del orden de un 23–32 % menor
  en los IPE de D-09);
- `modelo`, `tipo`, `h`, `b`, `clase`, `fuente` y `dimensiones`.

`clase` es obligatoria (ADR-007: `"NOR"` para dimensiones normalizadas de
catálogo, `"IDE"` para una geometría idealizada, `"SIN"`, `"HIP"`…) y
`fuente` describe su procedencia; la función no inventa ninguna de las dos.
Las propiedades calculadas son resultados numéricos (NUM) de esa geometría.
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
        It, metodo, modelo = _torsion_rectangulo(b, h), "Saint-Venant, serie exacta del rectángulo", "rectángulo macizo"
    elseif tipo === :tubo_rectangular
        necesita(:b, :h, :t); sobran(:b, :h, :t)
        b, h, t = d[:b], d[:h], d[:t]
        (2t < b && 2t < h) || throw(ArgumentError("tubo: el espesor t = $t debe ser menor que b/2 y h/2"))
        partes = [_rectangulo(b, h, 0.0), _hueco(_rectangulo(b - 2t, h - 2t, t))]
        Am, pm = (b - t) * (h - t), 2 * ((b - t) + (h - t))
        It, metodo, modelo = 4Am^2 * t / pm, "Bredt, pared delgada (4A_m²t/p_m)", "tubo de esquinas vivas (IDE)"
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
            # Cuatro enjutas junto al alma: sobre el ala inferior (crecen hacia
            # arriba) y bajo la superior (hacia abajo), a cada lado del alma.
            for (yc, sy) in ((tf, 1), (h - tf, -1)), sz in (1, -1)
                push!(partes, _enjuta(r, yc, sy, sz * tw / 2, sz))
            end
        end
        It = 2_torsion_rectangulo(b, tf) + _torsion_rectangulo(h - 2tf, tw)
        metodo = "suma de tres rectángulos (Saint-Venant) sin uniones ni acuerdos: cota inferior rigurosa (función de Prandtl admisible), aproximación por defecto"
        modelo = r > 0 ? "doble T con acuerdos interiores" : "doble T idealizada de tres rectángulos (sin acuerdos)"
    else
        throw(ArgumentError("tipo de sección desconocido: $tipo (válidos: :rectangular, :tubo_rectangular, :doble_t)"))
    end
    p = _componer(partes, d[:h])
    bmax = d[:b]
    masa = rho === nothing ? nothing : _positivo("rho", rho) * p.A
    return (tipo = tipo, modelo = modelo, A = p.A, I = p.I, I_z = p.I_z, y_G = p.y_G,
            W_sup = p.W_sup, W_inf = p.W_inf, W_el = min(p.W_sup, p.W_inf), W_z = 2p.I_z / bmax,
            I_t = It, metodo_I_t = metodo, h = d[:h], b = bmax, masa_lineal = masa,
            clase = _clase(clase), fuente = String(fuente),
            dimensiones = NamedTuple{Tuple(keys(dimensiones))}(Tuple(d[k] for k in keys(dimensiones))))
end
