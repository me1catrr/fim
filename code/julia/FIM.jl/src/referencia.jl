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

Convenios de unidades, signos y sistemas de referencia que
[`escribir_referencia`](@ref) añade a los metadatos de todo JSON de
referencia. Resumen de ADR-010 y ADR-012; la fuente de verdad son esos ADR.
"""
const CONVENCIONES = (
    unidades = (
        longitud = "m",
        fuerza = "N",
        momento = "N·m",
        tension = "Pa",
        modulo_elastico = "Pa",
        area = "m^2",
        inercia = "m^4",
        giro = "rad",
        energia = "J",
        rigidez_traslacion = "N/m",
        rigidez_giro = "N·m/rad",
    ),
    signos = (
        documento = "ADR-010 (planificacion/convenio-signos.md)",
        axil = "N > 0 a traccion",
        flector = "M > 0 si tracciona la fibra inferior (ybar < 0)",
        cortante = "V > 0 segun +ybar en la cara de normal +xbar; dM/dxbar = -V",
        acciones_nodales = "positivas segun los ejes; giros y momentos antihorarios positivos",
        calfem = "coincide con CALFEM en N, V y M (sin conversion)",
    ),
    sistemas = (
        documento = "ADR-012",
        global_fisico = "x eje de seguimiento; y vertical hacia arriba; z hacia la izquierda en la seccion",
        computacional_2d = "X2D = -z, Y2D = y; phi = theta_x, antihorario positivo; gravedad (0, -g)",
        local_barra = "xbar de i a j; ybar = xbar girado +90 grados",
        gdl = "por nodo (u_X, u_Y, phi) en el sistema 2D; numeracion nodo a nodo, base 1",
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
        throw(ArgumentError("el generador $ruta no está dentro de la raíz $raiz"))
    return join(splitpath(r), "/")      # separador «/» en cualquier sistema
end

"""
    raiz_repositorio()

Raíz del repositorio FIM, deducida de la ubicación del paquete
(`code/julia/FIM.jl`). Solo se usa para escribir rutas relativas en los
metadatos; nunca se guarda una ruta absoluta.
"""
raiz_repositorio() = normpath(joinpath(@__DIR__, "..", "..", "..", ".."))

"""
    escribir_referencia(destino, datos; generador, fecha,
                        estado = "borrador-ia", raiz = raiz_repositorio()) -> String

Escribe en `destino` un JSON de referencia (ADR-002) con un bloque
`metadatos` seguido de `datos`, y devuelve la ruta escrita.

# Argumentos

- `destino`: ruta del JSON, normalmente `data/referencia/<id>.json`.
- `datos`: objeto con los resultados (`NamedTuple`, `AbstractDict` o vector
  de `Pair`). No puede contener la clave `metadatos`.
- `generador`: ruta del script que llama a esta función (en los scripts,
  `@__FILE__`). Debe estar dentro de `raiz`.
- `fecha`: fecha de generación declarada por el script, `"AAAA-MM-DD"`.
  Es un dato del generador y no el reloj del sistema, para que regenerar
  sin cambios produzca los mismos bytes.
- `estado`: estado de validación (`borrador-ia` por defecto). Un script no
  puede declarar la aprobación docente.

# Metadatos añadidos

`esquema`, `generador` (ruta relativa a la raíz), `huella_generador`
(SHA-256 del script), `fim_jl` (versión del paquete), `julia` (versión),
`fecha`, `estado` y `convenciones` ([`CONVENCIONES`](@ref): unidades SI,
signos de ADR-010 y sistemas de ADR-012).

No se incluye el *commit*: el JSON se versiona en el mismo *commit* que lo
genera, de modo que su identificador no puede conocerse antes y lo haría
irreproducible. La huella del generador y la versión de `FIM.jl` identifican
el código; `git log` del propio JSON identifica el *commit*.

# Reproducibilidad

La salida es determinista: con el mismo código, los mismos datos y la misma
versión de Julia se obtienen los mismos bytes. La escritura es atómica
(fichero temporal y renombrado).
"""
function escribir_referencia(destino::AbstractString, datos;
                             generador::AbstractString,
                             fecha::AbstractString,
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
    isfile(generador) || throw(ArgumentError("no existe el generador $generador"))

    metadatos = (
        esquema = 1,
        generador = _relativa_a(generador, raiz),
        huella_generador = "sha256:" * bytes2hex(open(sha256, generador)),
        fim_jl = string(pkgversion(@__MODULE__)),
        julia = string(VERSION),
        fecha = String(fecha),
        estado = String(estado),
        convenciones = CONVENCIONES,
    )
    documento = vcat(Pair{String,Any}["metadatos" => metadatos], pares)

    mkpath(dirname(abspath(destino)))
    temporal = abspath(destino) * ".tmp"
    open(temporal, "w") do io
        escribir_json(io, documento)
    end
    mv(temporal, destino; force = true)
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
                print(io, Char(h))
                l.i += 5
                continue
            end
            escapes = Dict('"' => '"', '\\' => '\\', '/' => '/', 'n' => '\n',
                           'r' => '\r', 't' => '\t', 'b' => '\b', 'f' => '\f')
            haskey(escapes, e) || _fallo(l, "escape desconocido \\$e")
            print(io, escapes[e])
            l.i += 1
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
`Int`, el resto → `Float64`, `null` → `nothing`. No admite pares sustitutos
UTF-16 en los escapes `\\u` (el escritor nunca los produce).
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

Compara dos referencias leídas con [`leer_referencia`](@ref) y devuelve la
lista de diferencias (vacía si son equivalentes), cada una con su ruta
(`raiz.clave[i]`).

- Claves, longitudes, cadenas, booleanos y `null`: igualdad exacta.
- Números: |a − b| ≤ `rtol`·max(|a|, |b|). Sin tolerancia absoluta, a
  propósito: un JSON de referencia no debe guardar ruido de redondeo (por
  ejemplo, residuos del orden de 1e-13) como si fuera un resultado.

Se usa para comprobar que regenerar un JSON en otra plataforma solo cambia
los últimos bits (BLAS y LAPACK distintos), no para verificar resultados
científicos: eso lo hacen los tests con tolerancias justificadas.
"""
function diferencias_referencia(a, b; rtol::Real)
    difs = String[]
    _comparar!(difs, a, b, "raiz", Float64(rtol))
    return difs
end

function _comparar!(difs, a, b, ruta, rtol)
    if a isa AbstractDict && b isa AbstractDict
        for k in sort!(collect(union(keys(a), keys(b))))
            if !haskey(a, k)
                push!(difs, "$ruta.$k: solo en la segunda")
            elseif !haskey(b, k)
                push!(difs, "$ruta.$k: solo en la primera")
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
    elseif a isa Bool || b isa Bool
        a === b || push!(difs, "$ruta: $a ≠ $b")
    elseif a isa Real && b isa Real
        if !(a == b || abs(a - b) <= rtol * max(abs(a), abs(b)))
            push!(difs, "$ruta: $a ≠ $b (diferencia relativa $(abs(a - b) / max(abs(a), abs(b))))")
        end
    else
        isequal(a, b) || push!(difs, "$ruta: $(repr(a)) ≠ $(repr(b))")
    end
    return difs
end
