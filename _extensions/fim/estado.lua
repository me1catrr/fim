-- estado.lua: estado de un capítulo para la portada, leído de _versiones.yml.
-- Código original de FIM (MIT).
--
--   {{< estado F01 >}}
--
-- Escribe una etiqueta con el estado científico y editorial que el profesor
-- asigna en _versiones.yml (nunca se teclea en la portada) y, si el capítulo
-- tiene página (chapters/f01-*/index.qmd) y está en book.chapters, un enlace
-- para abrirlo. Sin
-- entrada en _versiones.yml: «En preparación». Un estado desconocido hace
-- fallar el render. Los estados válidos y sus rótulos se leen de
-- estado_capitulo.lua (una sola fuente).

local function error(msg)
  io.stderr:write("ERROR [fim] estado: " .. tostring(msg) .. "\n")
  os.exit(1)
end

-- Estados válidos y rótulos: los de estado_capitulo.lua, única fuente (se leen
-- de su tabla ESTADO_CIENTIFICO). En la portada se usa la parte del rótulo
-- anterior a « · ».
local ESTADOS = nil
local function estados()
  if ESTADOS then return ESTADOS end
  local f = io.open(quarto.utils.resolve_path("estado_capitulo.lua"), "r")
  if not f then error("no se encuentra estado_capitulo.lua") end
  local fuente = f:read("a")
  f:close()
  local tabla = fuente:match("local ESTADO_CIENTIFICO = (%b{})")
  if not tabla then error("estado_capitulo.lua no define ESTADO_CIENTIFICO") end
  ESTADOS = {}
  for clave, rotulo in tabla:gmatch('%["([%w%-]+)"%]%s*=%s*"([^"]+)"') do
    ESTADOS[clave] = rotulo:match("^(.-) · ") or rotulo
  end
  return ESTADOS
end

local function txt(x)
  if x == nil then return "" end
  return pandoc.utils.stringify(x)
end

local function raiz()
  if quarto and quarto.project and quarto.project.directory then return quarto.project.directory end
  return "."
end

-- Página del capítulo, relativa al proyecto: chapters/<id en minúsculas>-*/index.qmd.
local function pagina(id)
  local ok, entradas = pcall(pandoc.system.list_directory, raiz() .. "/chapters")
  if not ok then return nil end
  table.sort(entradas)
  local prefijo = id:lower() .. "-"
  for _, e in ipairs(entradas) do
    if e:sub(1, #prefijo) == prefijo then
      local f = io.open(raiz() .. "/chapters/" .. e .. "/index.qmd", "r")
      if f then
        f:close()
        return "chapters/" .. e .. "/index.qmd"
      end
    end
  end
  return nil
end

-- ¿Está la página en book.chapters (como ruta, como entrada `href:`/`text:` o
-- dentro de una parte)? Quarto pasa la configuración efectiva del libro,
-- perfiles incluidos, en meta.book.
local function en_el_libro(meta, ruta)
  local libro = meta.book and meta.book.chapters
  if libro == nil then return false end
  local encontrado = false
  local function recorrer(x)
    if encontrado or x == nil then return end
    local tipo = pandoc.utils.type(x)
    if tipo == "List" or tipo == "table" then
      if x.chapters ~= nil then recorrer(x.chapters) end
      if x.href ~= nil then recorrer(x.href) end
      for _, y in ipairs(x) do recorrer(y) end
    elseif tipo == "Inlines" or tipo == "string" then
      if pandoc.utils.stringify(x) == ruta then encontrado = true end
    end
  end
  recorrer(libro)
  return encontrado
end

local function offset()
  if quarto and quarto.project and quarto.project.offset then return quarto.project.offset end
  return "."
end

return {
  ["estado"] = function(args, _, meta)
    local id = txt(args[1])
    if not id:match("^F0[0-5]$") then error("uso {{< estado F01 >}} (F00–F05)") end
    local v = meta.versiones and meta.versiones[id]
    local clave, rotulo, version = "preparacion", "En preparación", ""
    if v ~= nil then
      clave = txt(v.estado)
      rotulo = estados()[clave]
      if rotulo == nil then error("estado no válido «" .. clave .. "» en «" .. id .. "» (_versiones.yml)") end
      if txt(v.version) ~= "" then version = " · v" .. txt(v.version) end
    end
    local partes = {
      pandoc.Span({ pandoc.Str(rotulo .. version) },
        pandoc.Attr("", { "fim-chip", "fim-chip-estado" }, { ["data-estado"] = clave, ["data-fim-estado-portada"] = id })),
    }
    -- Enlace solo si la página existe Y está en book.chapters: así funciona en
    -- el libro publicado (un fichero suelto no se enlaza).
    local ruta = pagina(id)
    if ruta and v ~= nil and en_el_libro(meta, ruta) then
      local destino = ruta
      if quarto.doc.is_format("html") then destino = offset() .. "/" .. ruta end
      table.insert(partes, pandoc.Space())
      table.insert(partes, pandoc.Link({ pandoc.Str("Abrir " .. id .. " →") }, destino, "",
        pandoc.Attr("", { "fim-chip", "fim-chip-enlace" })))
    end
    return pandoc.Span(partes)
  end,
}
