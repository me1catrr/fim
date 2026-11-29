-- figura.lua: contrato de las figuras SVG en línea de FIM (ADR-014).
-- Código original de FIM (MIT). Contrato en _extensions/fim/README.md, «Figuras».
--
-- Actúa sobre cada bloque HTML en bruto que contiene <svg class="fim-fig …">:
--   * exige <title> y <desc> no vacíos, viewBox con ancho ≤ 400 (escala
--     tipográfica legible a 375 px), sin width/height fijos y sin colores
--     escritos a mano (solo clases y tokens --fim-fig-*);
--   * añade role="img", ids a <title>/<desc> y aria-labelledby;
--   * con data-niveles exige elementos .fim-fig-tecnica y carga
--     assets/js/figuras.js, que añade el selector conceptual/técnica;
--   * si la página usa #fim-s-…, #fim-m-… o #fim-p-…, inserta una sola vez la
--     biblioteca de símbolos (figuras/simbolos.svg);
--   * datos de referencia (ADR-002): data-fim-datos="archivo ruta[; archivo ruta]"
--     vuelca en data-fim-valores los números de ese subárbol del JSON para el
--     módulo interactivo. Las cifras visibles se escriben con {{< num … >}},
--     que Quarto expande también dentro del SVG en bruto;
--   * data-fim-interactivo="nombre" carga assets/js/nombre.js (debe existir).
-- La figura numerada y su pie los pone Quarto (::: {#fig-…} … pie :::).

-- Quarto registra los errores de filtros y shortcodes pero termina el render con
-- código 0; aquí se aborta para que un contrato mal formado no se publique.
local function error(msg)
  io.stderr:write("ERROR figura: " .. msg .. "\n")
  os.exit(1)
end

local ANCHO_MAX = 400
local cuenta, con_niveles, usa_simbolos = 0, 0, false
local interactivos, orden_interactivos = {}, {}
local meta_doc = nil

local function es_html()
  return FORMAT == "html" or (FORMAT ~= nil and FORMAT:match("^html") ~= nil)
end

local function offset()
  if quarto and quarto.project and quarto.project.offset then return quarto.project.offset end
  return "."
end

local function attr(etiqueta, nombre)
  return etiqueta:match("%s" .. nombre:gsub("%-", "%%-") .. '%s*=%s*"([^"]*)"')
end

local function clases(etiqueta)
  local c = attr(etiqueta, "class")
  local t = {}
  if c then for x in c:gmatch("%S+") do t[x] = true end end
  return t
end

local function base_proyecto()
  if quarto and quarto.project and quarto.project.directory then return quarto.project.directory end
  return "."
end

local function carpeta_referencia()
  local c = meta_doc and meta_doc["fim-referencia"] and pandoc.utils.stringify(meta_doc["fim-referencia"]) or ""
  if c == "" then c = "data/referencia" end
  return c
end

local cache_json = {}
local function cargar_json(nombre, figura)
  if not nombre:match("^[%w%-_]+$") then error(figura .. ": nombre de JSON no válido «" .. nombre .. "»") end
  local ruta = base_proyecto() .. "/" .. carpeta_referencia() .. "/" .. nombre .. ".json"
  if cache_json[ruta] then return cache_json[ruta] end
  local f = io.open(ruta, "r")
  if not f then error(figura .. ": no existe " .. ruta) end
  local datos = pandoc.json.decode(f:read("a"), false)
  f:close()
  cache_json[ruta] = datos
  return datos
end

local function subarbol(datos, ruta, figura)
  local actual = datos
  for clave in ruta:gmatch("[^%.]+") do
    local k = tonumber(clave)
    if type(actual) ~= "table" then actual = nil
    elseif k ~= nil and actual[k] ~= nil then actual = actual[k]
    else actual = actual[clave] end
    if actual == nil then error(figura .. ": «" .. ruta .. "» no existe en el JSON de referencia") end
  end
  return actual
end

-- Números de un subárbol, con claves «ruta.clave» (listas desde 1).
local function aplanar(prefijo, v, salida)
  if type(v) == "number" then
    salida[prefijo] = v
  elseif type(v) == "table" then
    for k, x in pairs(v) do aplanar(prefijo .. "." .. tostring(k), x, salida) end
  end
end

local function escapar_attr(s)
  return (s:gsub("&", "&amp;"):gsub("'", "&#39;"):gsub("<", "&lt;"))
end

-- Inyecta los datos de referencia (data-fim-valores) en la etiqueta <svg>.
local function inyectar_datos(texto, etiqueta, nombre)
  local nueva = etiqueta
  local spec = attr(etiqueta, "data-fim-datos")
  if spec then
    local valores = {}
    for parte in spec:gmatch("[^;]+") do
      local archivo, ruta = parte:match("^%s*([%w%-_]+)%s+([%w%._%-]+)%s*$")
      if not archivo then error(nombre .. ": data-fim-datos admite «archivo ruta[; archivo ruta]»") end
      aplanar(ruta, subarbol(cargar_json(archivo, nombre), ruta, nombre), valores)
    end
    if next(valores) == nil then error(nombre .. ": data-fim-datos=«" .. spec .. "» no contiene números") end
    local json = pandoc.json.encode(valores)
    nueva = nueva:gsub("^<svg", function() return "<svg data-fim-valores='" .. escapar_attr(json) .. "'" end, 1)
  end
  return texto, nueva
end

-- Busca la etiqueta de apertura del <svg class="fim-fig"> (una por bloque).
local function svg_fim(texto)
  local hallado, ini_h, fin_h
  local pos = 1
  while true do
    local ini, fin = texto:find("<svg[%s>][^>]*>", pos)
    if not ini then break end
    local etiqueta = texto:sub(ini, fin)
    if clases(etiqueta)["fim-fig"] then
      if hallado then error("hay más de un <svg class=\"fim-fig\"> en el mismo bloque; usa un bloque por figura") end
      hallado, ini_h, fin_h = etiqueta, ini, fin
    end
    pos = fin + 1
  end
  return hallado, ini_h, fin_h
end

local function comprobar_colores(texto, nombre)
  local cuerpo = texto:gsub("<!%-%-.-%-%->", "")
  for _, prop in ipairs({ "fill", "stroke", "stop%-color", "color" }) do
    -- atributo (fill="#…") o declaración CSS (fill:#…); var(--x, #…) es válido.
    if cuerpo:find("[%s\"';]" .. prop .. "%s*=%s*[\"']%s*#") or cuerpo:find("[%s\"';{]" .. prop .. "%s*:%s*#") then
      error(nombre .. ": color escrito a mano en «" .. prop:gsub("%%", "") .. "»; usa las clases fim-fig-* o var(--fim-fig-…)")
    end
  end
  for _, f in ipairs({ "rgb%(", "rgba%(", "hsl%(", "hsla%(" }) do
    if cuerpo:find(f) then error(nombre .. ": color escrito a mano (" .. f:gsub("%%", "") .. "); usa los tokens --fim-fig-*") end
  end
end

local function procesar(bloque)
  local texto = bloque.text
  local etiqueta, ini, fin = svg_fim(texto)
  if not etiqueta then return nil end
  cuenta = cuenta + 1
  local base = attr(etiqueta, "id") or ("fimfig-" .. cuenta)
  local nombre = "figura «" .. base .. "»"

  -- Escala: viewBox obligatorio y ancho máximo.
  local vb = attr(etiqueta, "viewBox")
  if not vb then error(nombre .. ": falta viewBox") end
  local nums = {}
  for n in vb:gmatch("[-+]?[%d%.]+") do nums[#nums + 1] = tonumber(n) end
  if #nums ~= 4 or not nums[3] or nums[3] <= 0 or not nums[4] or nums[4] <= 0 then
    error(nombre .. ": viewBox mal formado («" .. vb .. "»)")
  end
  if nums[3] > ANCHO_MAX then
    error(nombre .. ": el viewBox mide " .. nums[3] .. " de ancho (máximo " .. ANCHO_MAX ..
      "); con más anchura los rótulos bajarían de 14 px a 375 px")
  end
  if etiqueta:find("%swidth%s*=") or etiqueta:find("%sheight%s*=") then
    error(nombre .. ": sin width ni height en el <svg>; el ancho lo pone el CSS (columna completa)")
  end

  -- Accesibilidad: título y descripción no vacíos.
  local t_ini, t_fin, t_attrs, t_texto = texto:find("<title([^>]*)>(.-)</title>", fin + 1)
  local d_ini, d_fin, d_attrs, d_texto = texto:find("<desc([^>]*)>(.-)</desc>", fin + 1)
  if not t_ini or t_texto:match("^%s*$") then error(nombre .. ": falta <title> (título breve de la figura)") end
  if not d_ini or d_texto:match("^%s*$") then error(nombre .. ": falta <desc> (descripción textual completa)") end

  comprobar_colores(texto, nombre)

  local niveles = attr(etiqueta, "data-niveles")
  if niveles then
    if niveles ~= "conceptual" and niveles ~= "tecnica" then
      error(nombre .. ": data-niveles admite «conceptual» o «tecnica» (vista inicial con JavaScript)")
    end
    if not texto:find("fim%-fig%-tecnica") then
      error(nombre .. ": data-niveles sin elementos .fim-fig-tecnica (nada que ocultar en la vista conceptual)")
    end
    con_niveles = con_niveles + 1
  end
  if texto:find("#fim%-[smp]%-") then usa_simbolos = true end

  local interactivo = attr(etiqueta, "data-fim-interactivo")
  if interactivo then
    if not interactivo:match("^[%w%-]+$") then error(nombre .. ": data-fim-interactivo no válido") end
    local js = base_proyecto() .. "/assets/js/" .. interactivo .. ".js"
    local f = io.open(js, "r")
    if not f then error(nombre .. ": data-fim-interactivo=«" .. interactivo .. "» pero no existe " .. js) end
    f:close()
    if not interactivos[interactivo] then
      interactivos[interactivo] = true
      orden_interactivos[#orden_interactivos + 1] = interactivo
    end
  end

  -- Datos de referencia: se sustituye el bloque y se recalculan las posiciones.
  local texto_datos, etiqueta_datos = inyectar_datos(texto, etiqueta, nombre)
  if texto_datos ~= texto or etiqueta_datos ~= etiqueta then
    texto = texto_datos:sub(1, ini - 1) .. etiqueta_datos .. texto_datos:sub(fin + 1)
    fin = ini + #etiqueta_datos - 1
    etiqueta = etiqueta_datos
    t_ini, t_fin, t_attrs, t_texto = texto:find("<title([^>]*)>(.-)</title>", fin + 1)
    d_ini, d_fin, d_attrs, d_texto = texto:find("<desc([^>]*)>(.-)</desc>", fin + 1)
  end

  -- Ids de título y descripción, y apertura del <svg> con role y aria-labelledby.
  local t_id = t_attrs:match('id%s*=%s*"([^"]*)"') or (base .. "-titulo")
  local d_id = d_attrs:match('id%s*=%s*"([^"]*)"') or (base .. "-desc")
  local nuevo_t = '<title id="' .. t_id .. '">' .. t_texto .. "</title>"
  local nuevo_d = '<desc id="' .. d_id .. '">' .. d_texto .. "</desc>"
  local nueva = etiqueta
  if not attr(etiqueta, "role") then nueva = nueva:gsub("^<svg", '<svg role="img"', 1) end
  if not attr(etiqueta, "aria-labelledby") then
    nueva = nueva:gsub("^<svg", '<svg aria-labelledby="' .. t_id .. " " .. d_id .. '"', 1)
  end
  nueva = nueva:gsub("^<svg", '<svg data-fim-figura="' .. base .. '"', 1)

  -- Recompone el bloque: título y descripción en su sitio, con ids.
  local partes = {}
  local orden = { { t_ini, t_fin, nuevo_t }, { d_ini, d_fin, nuevo_d } }
  table.sort(orden, function(a, b) return a[1] < b[1] end)
  partes[#partes + 1] = texto:sub(1, ini - 1) .. nueva
  local cursor = fin + 1
  for _, o in ipairs(orden) do
    partes[#partes + 1] = texto:sub(cursor, o[1] - 1) .. o[3]
    cursor = o[2] + 1
  end
  partes[#partes + 1] = texto:sub(cursor)
  return pandoc.RawBlock(bloque.format, table.concat(partes))
end

local function RawBlock(b)
  if b.format ~= "html" then return nil end
  return procesar(b)
end

local function leer(ruta)
  local f = io.open(ruta, "r")
  if not f then error("no se encuentra " .. ruta) end
  local t = f:read("a")
  f:close()
  return t
end

local function Pandoc(doc)
  if cuenta == 0 or not es_html() then return nil end
  if usa_simbolos then
    local ruta = quarto.utils.resolve_path("figuras/simbolos.svg")
    quarto.doc.include_text("after-body", leer(ruta))
  end
  for _, nombre in ipairs(orden_interactivos) do
    quarto.doc.include_text("after-body",
      '<script type="module" src="' .. offset() .. '/assets/js/' .. nombre .. '.js"></script>')
  end
  if con_niveles > 0 then
    quarto.doc.include_text("after-body",
      '<script type="module" src="' .. offset() .. '/assets/js/figuras.js"></script>')
  end
  return nil
end

return { { Meta = function(m) meta_doc = m; return nil end }, { RawBlock = RawBlock }, { Pandoc = Pandoc } }
