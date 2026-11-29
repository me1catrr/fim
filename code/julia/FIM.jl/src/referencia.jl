# Datos de referencia en JSON (ADR-002).
#
# Las cifras del libro, los interactivos y los tests de JavaScript salen de
# `data/referencia/*.json`, generados en Julia por los scripts de
# `code/julia/referencia/`. Este fichero contiene el escritor, un lector
# mínimo (para probar el escritor y comprobar la reproducibilidad) y la
# comparación tolerante entre dos referencias.
#
# Procedencia: el escritor está adaptado de
# `resistencia/scripts/generar_referencia_e01.jl` (repositorio
# me1catrr/resistencia, commit 3b2d487a5d065c80adf300a224f02261cb1ee3df,
# licencia MIT, © 2026 Rafael Castro Triguero). Cambios: escape JSON
# correcto de las cadenas (el original usaba `repr`, que produce sintaxis de
# Julia y no de JSON para `$` o caracteres de control), `nothing` como
# `null`, claves de diccionario ordenadas, `NamedTuple` como objeto, bloque
# `metadatos` con unidades, convenios, versiones y huella del generador,
# escritura atómica, lector y comparación tolerante.

using SHA: sha256

# ---------------------------------------------------------------------------
# Convenios que acompañan a toda referencia
# ---------------------------------------------------------------------------

"""
    CONVENCIONES

Convenios de unidades, signos, tensiones y sistemas de referencia que
[`escribir_referencia`](@ref) añade a los metadatos de todo JSON de
referencia. Es un resumen de la especificación del colector (§2 y §3),
de `planificacion/convenio-signos.md`, de ADR-010 y de ADR-012; la fuente de
verdad son esos documentos.
"""
const CONVENCIONES = (
    unidades = (
        documento = "especificación del colector §2: SI coherente (N, m, Pa, kg, s, rad)",
        longitud = "m",
        masa = "kg",
        tiempo = "s",
        fuerza = "N",
        momento = "N·m",
        carga_distribuida = "N/m",
        tension = "Pa",
        modulo_elastico = "Pa",
        deformacion = "adimensional (m/m)",
        area = "m²",
        inercia = "m⁴",
        densidad = "kg/m³",
        aceleracion = "m/s²",
        angulo = "rad (en el texto y en los interactivos, grados)",
        giro = "rad",
        energia = "J",
        densidad_energia = "J/m³",
        rigidez_traslacion = "N/m",
        rigidez_giro = "N·m/rad",
    ),
    tensiones = (
        documento = "planificacion/convenio-signos.md §1",
        signo = "tracción positiva",
        indices = "σ_ij: componente en la dirección j sobre el plano de normal i; positiva si apunta en el sentido positivo del eje j en la cara de normal exterior positiva",
        deformaciones = "ε_ij = (∂u_i/∂x_j + ∂u_j/∂x_i)/2, alargamiento positivo; distorsión ingenieril γ_ij = 2ε_ij (i ≠ j), positiva si el ángulo recto entre las fibras disminuye",
        voigt = "[εx, εy, εz, γxy, γxz, γyz] y [σx, σy, σz, τxy, τxz, τyz] (orden de hooke de CALFEM); estados planos [εx, εy, γxy] y [σx, σy, τxy]",
        principales = "λ₁ ≥ λ₂ ≥ λ₃; v₃ = v₁ × v₂ (base dextrógira)",
        cambio_de_base = "Q con los vectores de la nueva base por filas; A' = Q A Qᵀ",
        ejes = "(x, y, z) del punto material, declarados en cada problema; no se mezclan con los sistemas de ADR-012 sin declarar la transformación",
    ),
    signos = (
        documento = "ADR-010 (planificacion/convenio-signos.md)",
        axil = "N > 0 a tracción",
        flector = "M > 0 si tracciona la fibra inferior (ȳ < 0)",
        cortante = "V > 0 según +ȳ en la cara de normal +x̄",
        equilibrio = "dN/dx̄ = −q_x̄; dV/dx̄ = −q_ȳ; dM/dx̄ = −V",
        sentido_del_elemento = "el signo de M depende del sentido i→j: al invertirlo, M cambia de signo y N y V se conservan; los diagramas de M se dibujan del lado traccionado y los brazos se orientan alejándose del eje de seguimiento (ADR-012 §4)",
        acciones_nodales = "fuerzas y desplazamientos positivos según los ejes del sistema en que se expresan (X₂D, Y₂D en globales; x̄, ȳ en locales), en ambos extremos; giros y momentos antihorarios positivos (alrededor de +x físico)",
        calfem = "coincide con CALFEM en N, V y M (sin conversión)",
    ),
    sistemas = (
        documento = "ADR-012",
        global_fisico = "triedro dextrógiro; x: eje de seguimiento; y: vertical hacia arriba; z: hacia la izquierda en la sección; gravedad (0, −g, 0)",
        computacional_2d = "X₂D = −z, Y₂D = y; φ = θ_x, antihorario positivo; u_X = −u_z, u_Y = u_y; gravedad (0, −g)",
        local_barra = "x̄ de i a j; ȳ = x̄ girado +90° en el plano X₂D–Y₂D",
        gdl = "barra articulada: (u_X, u_Y) por nodo; viga-pórtico: (u_X, u_Y, φ) por nodo; numeración nodo a nodo, base 1",
    ),
)

# Estados de validación que puede declarar un script (AGENTS.md,
# «Gobernanza»). El estado final lo asigna solo el profesor, en
# `_versiones.yml`, y nunca un script.
const ESTADOS_SCRIPT = ("borrador-ia", "revision-cientifica",
                        "revision-computacional", "revision-tecnologica")

# ---------------------------------------------------------------------------
# Escritura JSON
# ---------------------------------------------------------------------------

# Número → texto JSON. `repr(::Float64)` da la representación más corta que
# vuelve exactamente al mismo `Float64` (ida y vuelta sin pérdida).
_numero_json(x::Bool) = x ? "true" : "false"
_numero_json(x::Integer) = string(x)
function _numero_json(x::Real)
    y = Float64(x)
    isfinite(y) || throw(ArgumentError("valor no finito en la referencia: $x"))
    y == 0 && return "0.0"            # evita «-0.0»
    return repr(y)
end

function _cadena_json(io::IO, s::AbstractString)
    print(io, '"')
    for c in s
        if c == '"'
            print(io, "\\\"")
        elseif c == '\\'
            print(io, "\\\\")
        elseif c == '\n'
            print(io, "\\n")
        elseif c == '\r'
            print(io, "\\r")
        elseif c == '\t'
            print(io, "\\t")
        elseif c < ' '
            print(io, "\\u", string(UInt16(c); base = 16, pad = 4))
        else
            print(io, c)
        end
    end
    print(io, '"')
end

_pares(x::NamedTuple) = [String(k) => v for (k, v) in pairs(x)]
_pares(x::AbstractDict) = sort!([string(k) => v for (k, v) in x]; by = first)
_pares(x::AbstractVector{<:Pair}) = [string(k) => v for (k, v) in x]

_es_objeto(x) = x isa NamedTuple || x isa AbstractDict || x isa AbstractVector{<:Pair}
_es_escalar(x) = x isa Union{Real,AbstractString,Symbol,Nothing}

function _json(io::IO, x, nivel::Int)
    sangria = "  "^nivel
    if _es_objeto(x)
        pares = _pares(x)
        claves = first.(pares)
        allunique(claves) || throw(ArgumentError("claves repetidas en un objeto JSON: $claves"))
        if isempty(pares)
            print(io, "{}")
            return
        end
        println(io, "{")
        for (i, (k, v)) in enumerate(pares)
            print(io, sangria, "  ")
            _cadena_json(io, k)
            print(io, ": ")
            _json(io, v, nivel + 1)
            println(io, i < length(pares) ? "," : "")
        end
        print(io, sangria, "}")
    elseif x isa AbstractMatrix
        # Matriz → lista de filas (fila i = x[i, :]).
        print(io, "[")
        for i in axes(x, 1)
            _json(io, collect(x[i, :]), nivel + 1)
            i < last(axes(x, 1)) && print(io, ", ")
        end
        print(io, "]")
    elseif (x isa AbstractVector || x isa Tuple) && all(_es_escalar, x)
        print(io, "[")
        for (i, v) in enumerate(x)
            _json(io, v, nivel + 1)
            i < length(x) && print(io, ", ")
        end
        print(io, "]")
    elseif x isa AbstractVector || x isa Tuple
        if isempty(x)
            print(io, "[]")
            return
        end
        println(io, "[")
        for (i, v) in enumerate(x)
            print(io, sangria, "  ")
            _json(io, v, nivel + 1)
            println(io, i < length(x) ? "," : "")
        end
        print(io, sangria, "]")
    elseif x === nothing
        print(io, "null")
    elseif x isa Real
        print(io, _numero_json(x))
    elseif x isa AbstractString
        _cadena_json(io, x)
    elseif x isa Symbol
        _cadena_json(io, String(x))
    else
        throw(ArgumentError("tipo no admitido en JSON: $(typeof(x))"))
    end
end

"""
    escribir_json(io, x)

Escribe `x` en JSON legible, con sangría de dos espacios y salida
determinista (mismos datos → mismos bytes).

Tipos admitidos: `NamedTuple`, `AbstractDict` (claves ordenadas
alfabéticamente), vector de `Pair` (en su orden), vectores, tuplas, matrices
(como lista de filas), números reales finitos, `Bool`, cadenas, `Symbol` y
`nothing` (`null`). Un valor no finito o un tipo desconocido lanza
`ArgumentError`.
"""
function escribir_json(io::IO, x)
    _json(io, x, 0)
    println(io)
    return nothing
end

# ---------------------------------------------------------------------------
# Metadatos y escritura de una referencia
# ---------------------------------------------------------------------------

function _relativa_a(ruta::AbstractString, raiz::AbstractString)
    r = relpath(abspath(ruta), abspath(raiz))
    (startswith(r, "..") || isabspath(r)) &&
        throw(ArgumentError("el fichero $ruta no está dentro de la raíz $raiz"))
    return join(splitpath(r), "/")      # separador «/» en cualquier sistema
end

"""
    raiz_repositorio()

Raíz del repositorio FIM, deducida de la ubicación del paquete
(`code/julia/FIM.jl`). Solo se usa para escribir rutas relativas en los
metadatos; nunca se guarda una ruta absoluta.
"""
raiz_repositorio() = normpath(joinpath(@__DIR__, "..", "..", "..", ".."))

_huella(ruta) = "sha256:" * bytes2hex(open(sha256, ruta))

# Ficheros que determinan el comportamiento de FIM.jl: su código fuente y el
# Manifest (versiones exactas de las dependencias).
function _ficheros_fim()
    dir = pkgdir(@__MODULE__)
    src = sort!([joinpath(dir, "src", f) for f in readdir(joinpath(dir, "src")) if endswith(f, ".jl")])
    return vcat(src, joinpath(dir, "Manifest.toml"))
end

"""
    escribir_referencia(destino, datos; generador, fecha, condicion, entradas = String[],
                        estado = "borrador-ia", raiz = raiz_repositorio()) -> String

Escribe en `destino` un JSON de referencia (ADR-002) con un bloque
`metadatos` seguido de `datos`, y devuelve la ruta escrita.

# Argumentos

- `destino`: ruta del JSON, normalmente `data/referencia/<id>.json`.
- `datos`: objeto con los resultados (`NamedTuple`, `AbstractDict` o vector
  de `Pair`). No puede contener la clave `metadatos`.
- `generador`: ruta del script que llama a esta función (en los scripts,
  `@__FILE__`). Debe estar dentro de `raiz`.
- `fecha`: `"AAAA-MM-DD"`, fecha de la última modificación **intencionada**
  del generador, de sus datos o de sus entradas; no es la fecha de
  ejecución. La declara el script (no se lee el reloj) para que regenerar
  sin cambios produzca los mismos bytes.
- `condicion`: número de condición κ ≥ 1 estimado del cálculo, normalmente
  el de la rigidez reducida escalada (`diagnosticar_rigidez(K, gdl).condicion`);
  1 si no se resuelve ningún sistema. Si alguna magnitud guardada se obtiene
  por cancelación, κ debe multiplicarse por el factor de amplificación.
  Fija la tolerancia de reproducibilidad (`scripts/comprobar_referencias.jl`).
- `entradas`: otros ficheros de los que dependen los datos (soluciones
  analíticas, modelos de ejemplo…), dentro de `raiz`.
- `estado`: estado de validación (`borrador-ia` por defecto). Un script no
  puede declarar la aprobación docente.

# Metadatos añadidos

- `esquema`, `generador` (ruta relativa a la raíz), `fecha`, `estado`;
- `fim_jl` (versión del paquete) y `julia` (versión);
- `condicion` (κ declarado);
- `huellas`: SHA-256 del generador, de las `entradas`, de cada
  `code/julia/FIM.jl/src/*.jl` y de `Manifest.toml`. Identifican el código
  que produjo los datos: cualquier cambio en ellos cambia el JSON, y la CI
  exige entonces regenerarlo;
- `convenciones` ([`CONVENCIONES`](@ref)).

No se incluye el *commit*: el JSON se versiona en el mismo *commit* que lo
genera, de modo que su identificador no puede conocerse antes y lo haría
irreproducible. Las huellas identifican el código; `git log` del propio JSON
identifica el *commit*.

# Reproducibilidad

La salida es determinista: en la misma plataforma (sistema operativo,
arquitectura, versión de Julia y bibliotecas numéricas que la acompañan:
OpenBLAS, libm) y con el mismo código y los mismos datos se obtienen los
mismos bytes. La escritura es atómica: fichero temporal y renombrado; si
falla, el temporal se borra.
"""
function escribir_referencia(destino::AbstractString, datos;
                             generador::AbstractString,
                             fecha::AbstractString,
                             condicion::Real,
                             entradas::AbstractVector{<:AbstractString} = String[],
                             estado::AbstractString = "borrador-ia",
                             raiz::AbstractString = raiz_repositorio())
    _es_objeto(datos) || throw(ArgumentError("`datos` debe ser un objeto (NamedTuple, diccionario o vector de pares)"))
    pares = _pares(datos)
    any(p -> first(p) == "metadatos", pares) &&
        throw(ArgumentError("la clave «metadatos» está reservada"))
    occursin(r"^\d{4}-\d{2}-\d{2}$", fecha) ||
        throw(ArgumentError("fecha «$fecha» no tiene el formato AAAA-MM-DD"))
    estado in ESTADOS_SCRIPT ||
        throw(ArgumentError("estado «$estado» no admitido en un script; admitidos: $(join(ESTADOS_SCRIPT, ", ")). La aprobación docente la asigna solo el profesor"))
    (isfinite(condicion) && condicion >= 1) ||
        throw(ArgumentError("condicion debe ser un número finito ≥ 1 (recibido: $condicion)"))
    for f in vcat(generador, entradas)
        isfile(f) || throw(ArgumentError("no existe el fichero $f"))
    end

    huellas = Pair{String,Any}[_relativa_a(generador, raiz) => _huella(generador)]
    for f in entradas
        push!(huellas, _relativa_a(f, raiz) => _huella(f))
    end
    for f in _ficheros_fim()
        push!(huellas, _relativa_a(f, raiz_repositorio()) => _huella(f))
    end
    metadatos = (
        esquema = 2,
        generador = _relativa_a(generador, raiz),
        fecha = String(fecha),
        estado = String(estado),
        fim_jl = string(pkgversion(@__MODULE__)),
        julia = string(VERSION),
        condicion = Float64(condicion),
        huellas = huellas,
        convenciones = CONVENCIONES,
    )
    documento = vcat(Pair{String,Any}["metadatos" => metadatos], pares)

    mkpath(dirname(abspath(destino)))
    temporal = abspath(destino) * ".tmp"
    try
        open(temporal, "w") do io
            escribir_json(io, documento)
        end
        mv(temporal, destino; force = true)
    catch
        rm(temporal; force = true)
        rethrow()
    end
    return String(destino)
end

# ---------------------------------------------------------------------------
# Lectura JSON mínima
# ---------------------------------------------------------------------------

mutable struct _Lector
    s::String
    i::Int
end

function _espacios!(l::_Lector)
    while l.i <= ncodeunits(l.s) && l.s[l.i] in (' ', '\n', '\r', '\t')
        l.i = nextind(l.s, l.i)
    end
end

_fallo(l::_Lector, msg) = throw(ArgumentError("JSON no válido en la posición $(l.i): $msg"))
_car(l::_Lector) = l.i <= ncodeunits(l.s) ? l.s[l.i] : _fallo(l, "fin inesperado")

function _esperar!(l::_Lector, c::Char)
    _espacios!(l)
    (l.i <= ncodeunits(l.s) && l.s[l.i] == c) || _fallo(l, "se esperaba «$c»")
    l.i = nextind(l.s, l.i)
end

function _valor!(l::_Lector)
    _espacios!(l)
    l.i <= ncodeunits(l.s) || _fallo(l, "fin inesperado")
    c = l.s[l.i]
    if c == '{'
        l.i += 1
        d = Dict{String,Any}()
        _espacios!(l)
        if _car(l) == '}'
            l.i += 1
            return d
        end
        while true
            _espacios!(l)
            k = _cadena!(l)
            haskey(d, k) && _fallo(l, "clave repetida «$k»")
            _esperar!(l, ':')
            d[k] = _valor!(l)
            _espacios!(l)
            if _car(l) == ','
                l.i += 1
            elseif _car(l) == '}'
                l.i += 1
                return d
            else
                _fallo(l, "se esperaba «,» o «}»")
            end
        end
    elseif c == '['
        l.i += 1
        v = Any[]
        _espacios!(l)
        if _car(l) == ']'
            l.i += 1
            return v
        end
        while true
            push!(v, _valor!(l))
            _espacios!(l)
            if _car(l) == ','
                l.i += 1
            elseif _car(l) == ']'
                l.i += 1
                return v
            else
                _fallo(l, "se esperaba «,» o «]»")
            end
        end
    elseif c == '"'
        return _cadena!(l)
    elseif startswith(SubString(l.s, l.i), "true")
        l.i += 4
        return true
    elseif startswith(SubString(l.s, l.i), "false")
        l.i += 5
        return false
    elseif startswith(SubString(l.s, l.i), "null")
        l.i += 4
        return nothing
    else
        m = match(r"-?(0|[1-9]\d*)(\.\d+)?([eE][+-]?\d+)?", l.s, l.i)
        (m === nothing || m.offset != l.i) && _fallo(l, "valor desconocido")
        l.i += ncodeunits(m.match)
        return (m.captures[2] === nothing && m.captures[3] === nothing) ?
               parse(Int, m.match) : parse(Float64, m.match)
    end
end

function _cadena!(l::_Lector)
    (l.i <= ncodeunits(l.s) && l.s[l.i] == '"') || _fallo(l, "se esperaba una cadena")
    l.i += 1
    io = IOBuffer()
    while true
        l.i <= ncodeunits(l.s) || _fallo(l, "cadena sin cerrar")
        c = l.s[l.i]
        if c == '"'
            l.i += 1
            return String(take!(io))
        elseif c == '\\'
            l.i += 1
            e = _car(l)
            if e == 'u'
                h = l.i + 4 <= ncodeunits(l.s) ? tryparse(UInt16, l.s[l.i+1:l.i+4]; base = 16) : nothing
                h === nothing && _fallo(l, "escape \\u no válido")
                0xd800 <= h <= 0xdfff && _fallo(l, "escape \\u de un par sustituto UTF-16 (no admitido)")
                print(io, Char(h))
                l.i += 5
                continue
            end
            escapes = Dict('"' => '"', '\\' => '\\', '/' => '/', 'n' => '\n',
                           'r' => '\r', 't' => '\t', 'b' => '\b', 'f' => '\f')
            haskey(escapes, e) || _fallo(l, "escape desconocido \\$e")
            print(io, escapes[e])
            l.i += 1
        elseif c < ' '
            _fallo(l, "carácter de control sin escapar dentro de una cadena")
        else
            print(io, c)
            l.i = nextind(l.s, l.i)
        end
    end
end

"""
    leer_referencia(ruta) -> Dict{String,Any}

Lee un JSON (en particular, uno escrito por [`escribir_referencia`](@ref)).
Lector mínimo para tests y comprobaciones de reproducibilidad: objetos →
`Dict{String,Any}`, listas → `Vector{Any}`, números sin punto ni exponente →
`Int`, el resto → `Float64`, `null` → `nothing`. Rechaza claves repetidas,
comas finales, ceros a la izquierda, caracteres de control sin escapar y
escapes `\\u` de pares sustitutos UTF-16 (el escritor nunca los produce).
"""
leer_referencia(ruta::AbstractString) = _leer_json(read(ruta, String))

function _leer_json(texto::AbstractString)
    l = _Lector(String(texto), 1)
    v = _valor!(l)
    _espacios!(l)
    l.i <= ncodeunits(l.s) && _fallo(l, "contenido sobrante")
    return v
end

# ---------------------------------------------------------------------------
# Comparación de dos referencias
# ---------------------------------------------------------------------------

"""
    diferencias_referencia(a, b; rtol) -> Vector{String}

Compara la referencia regenerada `a` con la versionada `b` (ambas leídas con
[`leer_referencia`](@ref)) y devuelve la lista de diferencias (vacía si son
equivalentes), cada una con su ruta (`raiz.clave[i]`).

- **Estructura:** claves (igualdad de conjuntos), longitudes y formas,
  cadenas, booleanos y `null`: igualdad exacta.
- **Números, por bloques:** un bloque es una lista numérica (vector o
  matriz, a cualquier profundidad) o un número suelto. Cada bloque se
  compara en norma infinito, ‖a − b‖∞ ≤ `rtol`·‖b‖∞. Así, las componentes
  pequeñas de una lista no producen falsos fallos (su tolerancia es la de
  la lista entera) y un cambio de signo de una componente significativa
  siempre se detecta (su diferencia es mayor que su propio valor).
- Un número suelto se compara con su propio valor: un JSON de referencia no
  debe guardar como escalar una magnitud nula en teoría (un residuo de
  10⁻¹³), que solo es ruido de redondeo.
- **Escalares que no se comparan en valor:** si un objeto declara
  `"no_comparar_valor": ["clave", …]`, cada una de esas claves debe existir
  en las dos referencias y ser en ambas un **escalar real** (no booleano);
  solo se comprueba eso, no su valor. Si la clave falta, es un contenedor u
  otro tipo, o es una clave reservada (`metadatos`, `no_comparar_valor`),
  es un fallo. Es para escalares que se recalculan a partir de datos que el
  propio JSON guarda y que sí se comparan (por ejemplo, la pendiente de un
  ajuste log–log a partir de los errores), y cuya sensibilidad al redondeo
  es mucho mayor que la de esos datos. Sus valores los vigilan los tests,
  recalculándolos con su propia tolerancia. La lista se compara exactamente
  y vale solo para las claves de ese mismo objeto.

Se usa para comprobar que regenerar un JSON en otra plataforma solo cambia
los últimos bits (BLAS y LAPACK distintos), no para verificar resultados
científicos: eso lo hacen los tests con sus tolerancias justificadas.
"""
function diferencias_referencia(a, b; rtol::Real)
    rtol >= 0 || throw(ArgumentError("rtol no puede ser negativo"))
    difs = String[]
    _comparar!(difs, a, b, "raiz", Float64(rtol))
    return difs
end

# Lista numérica (posiblemente anidada) → (valores aplanados, forma); o nothing.
function _bloque(x)
    x isa Real && !(x isa Bool) && return (Float64[x], ())
    x isa AbstractVector || return nothing
    isempty(x) && return nothing
    if all(e -> e isa Real && !(e isa Bool), x)
        return (Float64.(x), (length(x),))
    end
    partes = [_bloque(e) for e in x]
    any(p -> p === nothing || isempty(p[2]), partes) && return nothing
    allequal(p[2] for p in partes) || return nothing
    return (reduce(vcat, first.(partes)), (length(x), partes[1][2]...))
end

function _comparar!(difs, a, b, ruta, rtol)
    ba, bb = _bloque(a), _bloque(b)
    if ba !== nothing && bb !== nothing
        if ba[2] != bb[2]
            push!(difs, "$ruta: formas $(ba[2]) y $(bb[2])")
        else
            nb = maximum(abs, bb[1])
            d = maximum(abs, ba[1] .- bb[1])
            if d > rtol * nb
                k = argmax(abs.(ba[1] .- bb[1]))
                push!(difs, "$ruta: ‖a − b‖∞ = $d > rtol·‖b‖∞ = $(rtol * nb) " *
                            "(mayor diferencia en la componente $k: $(ba[1][k]) frente a $(bb[1][k]))")
            end
        end
    elseif a isa AbstractDict && b isa AbstractDict
        exentos = get(b, "no_comparar_valor", nothing)
        if exentos !== nothing && !(exentos isa AbstractVector && all(x -> x isa AbstractString, exentos))
            push!(difs, "$ruta.no_comparar_valor: debe ser una lista de nombres de clave")
            exentos = String[]
        end
        exentos = exentos === nothing ? String[] : exentos
        for k in exentos
            k in ("metadatos", "no_comparar_valor") && push!(difs, "$ruta.no_comparar_valor: «$k» es una clave reservada")
            (haskey(a, k) && haskey(b, k)) || push!(difs, "$ruta.no_comparar_valor: «$k» no existe en las dos referencias")
        end
        for k in sort!(collect(union(keys(a), keys(b))))
            if !haskey(a, k)
                push!(difs, "$ruta.$k: solo en la versionada")
            elseif !haskey(b, k)
                push!(difs, "$ruta.$k: solo en la regenerada")
            elseif k in exentos && !(k in ("metadatos", "no_comparar_valor"))
                # Solo se exige un escalar real (no booleano) en las dos.
                escalar(x) = x isa Real && !(x isa Bool)
                (escalar(a[k]) && escalar(b[k])) ||
                    push!(difs, "$ruta.$k (no_comparar_valor): debe ser un escalar real en las dos referencias ($(typeof(a[k])), $(typeof(b[k])))")
            else
                _comparar!(difs, a[k], b[k], "$ruta.$k", rtol)
            end
        end
    elseif a isa AbstractVector && b isa AbstractVector
        if length(a) != length(b)
            push!(difs, "$ruta: longitudes $(length(a)) y $(length(b))")
        else
            for i in eachindex(a, b)
                _comparar!(difs, a[i], b[i], "$ruta[$i]", rtol)
            end
        end
    else
        (typeof(a) == typeof(b) && isequal(a, b)) || push!(difs, "$ruta: $(repr(a)) ≠ $(repr(b))")
    end
    return difs
end
