-- =============================================================================
-- foto.lua: fotografías propias de La Africana (FOT-xx) sin versionarlas.
--
--   {{< foto FOT-03 >}}
--
-- Por defecto muestra la ALTERNATIVA TEXTUAL (descripción + pie). Solo muestra la
-- imagen si el render es local con FIM_FOTOS_LOCALES=1 y existe el derivado en
-- assets/fotos-privadas/ (carpeta ignorada por Git; lo genera
-- scripts/derivar_fotos.py). Así CI, Pages y cualquier artefacto público nunca
-- contienen las fotos. Catálogo público: data/fotos.yml. Código original de FIM.
-- =============================================================================

-- Quarto registra los errores de filtros y shortcodes pero termina el render con
-- éxito; en FIM un contrato mal formado debe impedir publicar: se sale con código 1.
local function error(msg)
  io.stderr:write("ERROR [fim] " .. tostring(msg) .. "\n")
  os.exit(1)
end

local catalogo = nil

local function str(x)
  if x == nil then return nil end
  local s = pandoc.utils.stringify(x)
  if s == "" then return nil end
  return s
end

local function base()
  return (quarto and quarto.project and quarto.project.directory) or "."
end

local function cargar()
  if catalogo then return catalogo end
  local ruta = base() .. "/data/fotos.yml"
  local f = io.open(ruta, "r")
  if f == nil then error("foto: no existe " .. ruta) end
  local doc = pandoc.read("---\n" .. f:read("*a") .. "\n---\n", "markdown")
  f:close()
  catalogo = { pie = str(doc.meta.pie), fotos = {} }
  for _, e in ipairs(doc.meta.fotos or {}) do
    catalogo.fotos[str(e.id)] = {
      derivado = str(e.derivado), alt = str(e.alt), descripcion = str(e.descripcion),
    }
  end
  return catalogo
end

local function existe(ruta)
  local f = io.open(ruta, "rb")
  if f then f:close(); return true end
  return false
end

return {
  ["foto"] = function(args)
    local id = str(args[1])
    if id == nil then error("foto: uso {{< foto FOT-xx >}}") end
    local c = cargar()
    local e = c.fotos[id]
    if e == nil then error("foto: «" .. id .. "» no está en data/fotos.yml") end
    if e.derivado == nil or not e.derivado:match("^[%w%-]+%.jpg$") then
      error("foto: derivado no válido para «" .. id .. "» (solo .jpg)")
    end
    local pie = pandoc.Inlines({ pandoc.Str(c.pie) })
    local local_ok = os.getenv("FIM_FOTOS_LOCALES") == "1"
      and existe(base() .. "/assets/fotos-privadas/" .. e.derivado)
    if local_ok then
      local img = pandoc.Image({ pandoc.Str(e.alt) }, "/assets/fotos-privadas/" .. e.derivado, "",
        pandoc.Attr("", {}, { alt = e.alt }))
      return pandoc.Div({ pandoc.Figure({ pandoc.Plain({ img }) }, { pandoc.Plain(pie) }) },
        pandoc.Attr("", { "fim-foto" }, { ["data-fim-foto"] = id, ["data-fim-foto-modo"] = "imagen" }))
    end
    return pandoc.Div({
      pandoc.Para({ pandoc.Strong({ pandoc.Str("Fotografía " .. id .. " (no incluida en esta versión). ") }),
        pandoc.Str(e.descripcion) }),
      pandoc.Para({ pandoc.Emph(pie) }),
    }, pandoc.Attr("", { "fim-foto", "fim-foto-alternativa" },
      { ["data-fim-foto"] = id, ["data-fim-foto-modo"] = "alternativa", role = "note" }))
  end,
}
