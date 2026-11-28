-- =============================================================================
-- ejercicios.lua: convierte los divs ::: {.ejercicio …} en tarjetas interactivas.
--
-- Adaptado de resistencia@3b2d487, scripts/lua/ejercicios.lua
-- (MIT, © 2026 Rafael Castro Triguero). Cambios en FIM: ruta assets/js/,
-- bloques ::: {.diagnostico caso="signo|unidades|factor|valor|otro"} con
-- retroalimentación por error esperado, y validación estricta del contrato
-- (tipo, respuesta numérica, tolerancias, unidad de la tabla cerrada, casos):
-- un ejercicio mal formado hace fallar el render. Contrato completo en
-- _extensions/fim/README.md. Registro en planificacion/procedencia.md.
--
-- Estructura de entrada (a mano o generada por el shortcode `pregunta`):
--
--   ::: {#e01-q01 .ejercicio tipo="opcion" nivel="2" clase="si" intentos="2" respuesta="2"}
--   Enunciado (cualquier bloque).
--
--   ::: opciones
--   1. Texto de la opción 1
--      - Por qué no es correcta (retroalimentación, sublista)
--   2. Texto de la opción 2
--      - Por qué sí
--   :::
--   ::: pista
--   Primera pista.
--   :::
--   ::: solucion
--   Solución desarrollada.
--   :::
--   :::
--
-- Tipos: opcion, vf, numerico, error, prediccion, grafica, reflexion, oral, problema.
-- Atributos: tipo, nivel (1-4), clase (si), intentos, respuesta, tol, tolrel,
-- unidad, razonado (si), multiple (si). Los renombra a data-* para ejercicios.js.
-- Este filtro solo estructura el HTML; la interacción es de ejercicios.js, que se
-- carga como archivo. Sin JavaScript, todo (incluida la solución) queda visible.
-- =============================================================================

-- Quarto registra los errores de filtros y shortcodes pero termina el render con
-- éxito; en FIM un contrato mal formado debe impedir publicar: se sale con código 1.
local function error(msg)
  io.stderr:write("ERROR [fim] " .. tostring(msg) .. "\n")
  os.exit(1)
end

local TIPOS = {
  opcion = true, vf = true, numerico = true, error = true, prediccion = true,
  grafica = true, reflexion = true, oral = true, problema = true,
}
local ATRIBUTOS = { "tipo", "nivel", "clase", "intentos", "respuesta", "tol", "tolrel",
                    "unidad", "razonado", "multiple", "duracion", "desbloquea", "fuente" }

-- Metadatos del documento (primer pase): carpeta del JSON de referencia.
local meta_doc = nil

local function en_capitulo()
  local f = quarto and quarto.doc and quarto.doc.input_file or ""
  return f:match("[/\\]chapters[/\\]") ~= nil
end

-- Valor numérico del JSON de referencia: fuente = "archivo ruta.con.puntos" (ADR-002).
local function valor_referencia(id, fuente)
  local nombre, ruta = fuente:match("^(%S+)%s+(%S+)$")
  if nombre == nil then fallar(id, "fuente debe ser «archivo ruta.con.puntos»: " .. fuente) end
  local carpeta = meta_doc and meta_doc["fim-referencia"] and pandoc.utils.stringify(meta_doc["fim-referencia"]) or ""
  if carpeta == "" then carpeta = "data/referencia" end
  local base = (quarto and quarto.project and quarto.project.directory) or "."
  local f = io.open(base .. "/" .. carpeta .. "/" .. nombre .. ".json", "r")
  if f == nil then fallar(id, "no existe " .. carpeta .. "/" .. nombre .. ".json") end
  local actual = pandoc.json.decode(f:read("*a"), false)
  f:close()
  for clave in ruta:gmatch("[^%.]+") do
    if type(actual) ~= "table" then fallar(id, "«" .. fuente .. "» no existe") end
    local k = tonumber(clave)
    if k ~= nil and actual[k] ~= nil then actual = actual[k] else actual = actual[clave] end
    if actual == nil then fallar(id, "«" .. fuente .. "» no existe (falta «" .. clave .. "»)") end
  end
  if type(actual) ~= "number" then fallar(id, "«" .. fuente .. "» no es un número") end
  return actual
end
local CASOS = { signo = true, unidades = true, factor = true, valor = true, otro = true }
local UNIDADES = {
  ["N"] = true, ["kN"] = true, ["m"] = true, ["mm"] = true, ["Pa"] = true, ["MPa"] = true,
  ["GPa"] = true, ["N·m"] = true, ["kN·m"] = true, ["rad"] = true, ["°"] = true,
}

local function numero(s)
  if s == nil then return nil end
  local t = tostring(s):gsub("−", "-"):gsub(",", ".")
  return tonumber(t)
end

local function fallar(id, msg)
  error("ejercicios.lua [" .. tostring(id) .. "]: " .. msg)
end

local NIVELES = { "Fundamentos", "Aplicación", "Integración", "Desafío (opcional)" }
local ETIQUETA_TIPO = {
  opcion = "Opción múltiple", vf = "Verdadero o falso", numerico = "Respuesta numérica",
  error = "Encuentra el error", prediccion = "Predicción", grafica = "Interpreta la gráfica",
  reflexion = "Reflexión", oral = "Para comentar en voz alta", problema = "Problema",
}

local cuenta = 0
local avisado = false

local function es_html()
  return FORMAT == "html" or (FORMAT ~= nil and FORMAT:match("^html") ~= nil)
end

local function offset()
  if quarto and quarto.project and quarto.project.offset then return quarto.project.offset end
  return "."
end

local function si(v)
  return v ~= nil and (v == "si" or v == "sí" or v == "true" or v == "1")
end

local function div(clases, contenido, atributos)
  return pandoc.Div(contenido, pandoc.Attr("", clases, atributos or {}))
end

-- Convierte el primer OrderedList/BulletList de un div en opciones con feedback.
local function convertir_lista(contenedor, clase_item)
  local lista
  for _, b in ipairs(contenedor.content) do
    if b.t == "OrderedList" or b.t == "BulletList" then lista = b; break end
  end
  if lista == nil then return nil end
  local salida = pandoc.List()
  for i, item in ipairs(lista.content) do
    local bloques = pandoc.List(item)
    local feedback = pandoc.List()
    if #bloques > 1 and bloques[#bloques].t == "BulletList" then
      local fb = bloques:remove(#bloques)
      for _, sub in ipairs(fb.content) do feedback:extend(sub) end
    end
    local partes = { div({ "ej-texto" }, bloques) }
    if #feedback > 0 then partes[#partes + 1] = div({ "ej-feedback" }, feedback) end
    salida:insert(div({ clase_item }, partes, { ["data-indice"] = tostring(i) }))
  end
  return salida
end

local function Div(el)
  if not es_html() then return nil end
  if not el.classes:includes("ejercicio") then return nil end

  local tipo = el.attributes["tipo"]
  if tipo == nil or not TIPOS[tipo] then
    fallar(el.identifier, "tipo no válido «" .. tostring(tipo) .. "»")
  end
  cuenta = cuenta + 1
  local id = el.identifier
  if id == nil or id == "" then
    fallar("sin id", "todo ejercicio necesita un id estable (#id)")
  end
  local capitulo = en_capitulo()
  if capitulo and el.attributes["intentos"] ~= nil then
    fallar(id, "en los capítulos los intentos son ilimitados: no se usa «intentos» (microevaluación)")
  end
  local dur = el.attributes["duracion"]
  if dur ~= nil and (numero(dur) == nil or numero(dur) <= 0 or numero(dur) > 15) then
    fallar(id, "duracion debe ser un número de minutos entre 0 y 15")
  end
  local des = el.attributes["desbloquea"]
  if des ~= nil and (tipo ~= "prediccion" or not des:match("^[%w%-_]+$")) then
    fallar(id, "desbloquea solo vale en «prediccion» y es un id sin «#»")
  end
  if tipo == "numerico" then
    local fuente = el.attributes["fuente"]
    if fuente ~= nil and el.attributes["respuesta"] == nil then
      el.attributes["respuesta"] = string.format("%.15g", valor_referencia(id, fuente))
    end
    if capitulo and fuente == nil then
      fallar(id, "en los capítulos la respuesta numérica sale del JSON de Julia: usa fuente= (ADR-002)")
    end
    if numero(el.attributes["respuesta"]) == nil then
      fallar(id, "un ejercicio numérico necesita respuesta numérica")
    end
    for _, k in ipairs({ "tol", "tolrel" }) do
      local v = el.attributes[k]
      if v ~= nil and (numero(v) == nil or numero(v) < 0) then
        fallar(id, k .. " debe ser un número no negativo")
      end
    end
    local u = el.attributes["unidad"]
    if u ~= nil and not UNIDADES[u] then
      fallar(id, "unidad «" .. u .. "» fuera de la tabla cerrada (N, kN, m, mm, Pa, MPa, GPa, N·m, kN·m, rad, °)")
    end
  end

  local nivel = tonumber(el.attributes["nivel"] or "")
  local enunciado, opciones, pistas, solucion, razonamiento = pandoc.List(), nil, pandoc.List(), nil, nil
  local diagnosticos = pandoc.List()
  for _, b in ipairs(el.content) do
    if b.t == "Div" and (b.classes:includes("opciones") or b.classes:includes("pasos")) then
      opciones = convertir_lista(b, b.classes:includes("pasos") and "ej-paso" or "ej-opcion")
    elseif b.t == "Div" and b.classes:includes("pista") then
      pistas:insert(div({ "ej-pista" }, b.content))
    elseif b.t == "Div" and b.classes:includes("solucion") then
      solucion = div({ "ej-solucion" }, b.content)
    elseif b.t == "Div" and b.classes:includes("razonamiento") then
      razonamiento = div({ "ej-razonamiento" }, b.content)
    elseif b.t == "Div" and b.classes:includes("diagnostico") then
      local caso = b.attributes["caso"]
      if caso == nil or not CASOS[caso] then
        fallar(id, "diagnóstico con caso no válido «" .. tostring(caso) .. "»")
      end
      if tipo ~= "numerico" then fallar(id, "los diagnósticos solo se usan en ejercicios numéricos") end
      local attrs = { ["data-caso"] = caso }
      if caso == "factor" then
        if numero(b.attributes["factor"]) == nil then fallar(id, "diagnóstico «factor» sin factor numérico") end
        attrs["data-factor"] = b.attributes["factor"]
      elseif caso == "valor" then
        -- El valor erróneo esperado sale del JSON (fuente=) o, fuera de los capítulos, de valor=.
        local vfuente = b.attributes["fuente"]
        if vfuente ~= nil and b.attributes["valor"] ~= nil then
          fallar(id, "diagnóstico «valor»: usa fuente= o valor=, no ambos")
        end
        if vfuente ~= nil then
          attrs["data-valor"] = string.format("%.15g", valor_referencia(id, vfuente))
          attrs["data-fuente"] = vfuente
        else
          if capitulo then
            fallar(id, "en los capítulos el diagnóstico «valor» toma el valor del JSON: usa fuente= (ADR-002)")
          end
          if numero(b.attributes["valor"]) == nil then fallar(id, "diagnóstico «valor» sin valor numérico") end
          attrs["data-valor"] = b.attributes["valor"]
        end
      end
      local rotulo = pandoc.Para({ pandoc.Strong({ pandoc.Str("Diagnóstico:") }), pandoc.Space() })
      local cont = pandoc.List({ rotulo })
      cont:extend(b.content)
      diagnosticos:insert(div({ "ej-diagnostico" }, cont, attrs))
    else
      enunciado:insert(b)
    end
  end

  local insignias = pandoc.List()
  if nivel and NIVELES[nivel] then
    insignias:insert(pandoc.Span({ pandoc.Str("Nivel " .. nivel .. " · " .. NIVELES[nivel]) },
      pandoc.Attr("", { "ej-insignia", "ej-nivel-" .. nivel })))
  end
  if si(el.attributes["clase"]) then
    insignias:insert(pandoc.Span({ pandoc.Str("Para clase") }, pandoc.Attr("", { "ej-insignia", "ej-clase" })))
  end
  insignias:insert(pandoc.Span({ pandoc.Str(ETIQUETA_TIPO[tipo]) }, pandoc.Attr("", { "ej-insignia", "ej-tipo" })))
  if dur ~= nil then
    insignias:insert(pandoc.Span({ pandoc.Str("≈ " .. dur:gsub("%.", ",") .. " min") },
      pandoc.Attr("", { "ej-insignia", "ej-duracion" })))
  end

  -- Validación pedagógica en los capítulos (directriz de microevaluación).
  if capitulo then
    if solucion == nil then fallar(id, "en los capítulos todo ejercicio lleva ::: solucion explicada") end
    if opciones ~= nil then
      for i, op in ipairs(opciones) do
        local con_fb = false
        for _, parte in ipairs(op.content) do
          if parte.t == "Div" and parte.classes:includes("ej-feedback") then con_fb = true end
        end
        if not con_fb then fallar(id, "la opción " .. i .. " no tiene retroalimentación (sublista)") end
      end
    end
    if tipo == "numerico" and #pistas == 0 and #diagnosticos == 0 then
      fallar(id, "un numérico de capítulo necesita al menos una pista o un diagnóstico")
    end
  end

  local partes = pandoc.List()
  partes:insert(div({ "ej-cabecera" }, { pandoc.Plain(insignias:map(function(s) return s end)) }))
  partes:insert(div({ "ej-enunciado" }, enunciado))
  if opciones then
    local clase = (tipo == "error") and "ej-pasos" or "ej-opciones"
    partes:insert(div({ clase }, opciones))
  end
  if #pistas > 0 then partes:insert(div({ "ej-pistas" }, pistas)) end
  if #diagnosticos > 0 then partes:insert(div({ "ej-diagnosticos" }, diagnosticos)) end
  if razonamiento then partes:insert(razonamiento) end
  if solucion then partes:insert(solucion) end

  local atributos = { ["data-tipo"] = tipo }
  for _, a in ipairs(ATRIBUTOS) do
    local v = el.attributes[a]
    if v ~= nil and a ~= "tipo" then atributos["data-" .. a] = v end
  end
  atributos["role"] = "group"
  atributos["aria-label"] = ETIQUETA_TIPO[tipo]

  local clases = { "ejercicio", "ej-" .. tipo }
  local nuevo = pandoc.Div(partes, pandoc.Attr(id, clases, atributos))

  if not avisado then
    avisado = true
    local aviso = div({ "aviso", "aviso-ejercicios" }, {
      pandoc.Para({ pandoc.Strong({ pandoc.Str("Cuestiones formativas y locales. ") }),
        pandoc.Str("Se corrigen en tu navegador: no se envía ni se guarda nada en ningún servidor " ..
                   "y no cuentan para la nota. Tu progreso se recuerda solo en este navegador.") }),
    })
    return { aviso, nuevo }
  end
  return nuevo
end

local function Pandoc(doc)
  if cuenta == 0 or not es_html() then return nil end
  quarto.doc.include_text("after-body",
    '<script type="module" src="' .. offset() .. '/assets/js/ejercicios.js"></script>')
  return nil
end

return { { Meta = function(m) meta_doc = m; return nil end }, { Div = Div }, { Pandoc = Pandoc } }
