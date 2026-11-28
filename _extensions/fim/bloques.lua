-- =============================================================================
-- bloques.lua: bloques didácticos con borde, icono y rótulo de texto.
--
-- Adaptado de resistencia@3b2d487, scripts/lua/bloques.lua
-- (MIT, © 2026 Rafael Castro Triguero). Cambios: rótulos de FIM (momentos
-- Antes/Durante/Después/Profundizar, convenio de signos, verificación, clase de
-- dato), sin figuras TikZ ni bloques de modo clase. Registro en
-- planificacion/procedencia.md.
--
--   ::: {.definicion titulo="Tensión"} … :::  →  recuadro «Definición · Tensión».
--   ::: {.clase-dato clase="HIP"} … :::        →  «Clase de dato · Hipótesis docente».
--   ::: {.profundizar titulo="…"} … :::        →  <details> plegado, voluntario.
--   ::: {.resolucion} … :::                    →  <details> con la resolución.
--
-- Cajas culturales (directriz «Historia, ciencia e ingeniería», 2026-11-28):
--   historia · idea-calculo · mundo-real · sabias · fallo
-- Cada una DEBE contener ::: fuentes (referencias verificables); si falta, el
-- render falla. ::: reflexion añade una pregunta opcional.
--
-- El color nunca es la única señal: el rótulo es texto y el icono lo pone el
-- CSS. Una clase desconocida en `clase-dato` hace fallar el render.
-- =============================================================================

-- Quarto registra los errores de filtros y shortcodes pero termina el render con
-- éxito; en FIM un contrato mal formado debe impedir publicar: se sale con código 1.
local function error(msg)
  io.stderr:write("ERROR [fim] " .. tostring(msg) .. "\n")
  os.exit(1)
end

local ROTULO = {
  ["antes"] = "Antes de clase",
  ["durante"] = "Durante la sesión",
  ["despues"] = "Después: trabajo autónomo",
  ["definicion"] = "Definición",
  ["teorema"] = "Teorema",
  ["ejemplo"] = "Ejemplo",
  ["advertencia"] = "Atención",
  ["idea-clave"] = "Idea clave",
  ["hipotesis"] = "Hipótesis y ámbito de validez",
  ["convenio"] = "Convenio de signos",
  ["verificacion"] = "Verificación",
  ["historia"] = "Historia de la ingeniería",
  ["idea-calculo"] = "La idea que cambió el cálculo",
  ["mundo-real"] = "Ingeniería en el mundo real",
  ["sabias"] = "¿Sabías que…?",
  ["fallo"] = "Cuando la ingeniería falla",
  ["errores"] = "Errores frecuentes",
  ["clase-dato"] = "Clase de dato",
}

local CULTURALES = { historia = true, ["idea-calculo"] = true, ["mundo-real"] = true, sabias = true, fallo = true }

-- Clases de dato (ADR-007). Los códigos son los de la especificación del colector.
local CLASE_DATO = {
  ["DOC-LA"] = "Documentado · La Africana",
  ["DOC-OP"] = "Documentado · otras plantas",
  ["NOR"] = "Normativa",
  ["MED"] = "Medido",
  ["NUM"] = "Resultado numérico",
  ["IDE"] = "Geometría idealizada",
  ["SIN"] = "Parámetro sintético",
  ["HIP"] = "Hipótesis docente",
}

local function esc(t)
  return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- Un título puede llevar fórmulas ($\sigma_A$): se interpreta como Markdown.
local function inlines_titulo(texto)
  local ok, doc = pcall(pandoc.read, texto, "markdown")
  local b = ok and doc.blocks[1] or nil
  if b ~= nil and (b.t == "Para" or b.t == "Plain") then return pandoc.Inlines(b.content) end
  return pandoc.Inlines({ pandoc.Str(texto) })
end

local function html_inlines(inlines)
  return (pandoc.write(pandoc.Pandoc({ pandoc.Plain(inlines) }), "html"):gsub("%s+$", ""))
end

local function es_html()
  return FORMAT == "html" or (FORMAT ~= nil and FORMAT:match("^html") ~= nil)
end

local function plegable(el, clases, resumen_base)
  local titulo = el.attributes["titulo"]
  local resumen = esc(resumen_base)
  if titulo ~= nil and titulo ~= "" then
    resumen = resumen .. ": " .. html_inlines(inlines_titulo(titulo))
  end
  local abierto = (el.attributes["abierto"] == "si") and " open" or ""
  local salida = pandoc.List({ pandoc.RawBlock("html",
    '<details class="' .. table.concat(clases, " ") .. '"' .. abierto .. '><summary>' .. resumen .. '</summary>') })
  salida:extend(el.content)
  salida:insert(pandoc.RawBlock("html", "</details>"))
  return salida
end

local function subbloque(el, clase, rotulo)
  local cab = pandoc.Div({ pandoc.Plain({ pandoc.Strong({ pandoc.Str(rotulo) }) }) },
    pandoc.Attr("", { "fim-subtitulo" }))
  local cont = pandoc.List({ cab })
  cont:extend(el.content)
  return pandoc.Div(cont, pandoc.Attr("", { clase }))
end

local function tiene_fuentes(bloques)
  for _, b in ipairs(bloques) do
    if b.t == "Div" and b.classes:includes("fim-fuentes") then return true end
  end
  return false
end

local function Div(el)
  if not es_html() then return nil end

  -- Partes de las cajas culturales (se procesan antes que la caja: el filtro
  -- recorre de dentro afuera).
  if el.classes:includes("fuentes") then return subbloque(el, "fim-fuentes", "Fuentes") end
  if el.classes:includes("reflexion") then return subbloque(el, "fim-reflexion", "Para reflexionar") end

  if el.classes:includes("profundizar") or el.classes:includes("profundiza") then
    return plegable(el, { "bloque", "bloque-profundizar" }, "Para profundizar · voluntario, no computa en la carga")
  end
  if el.classes:includes("codigo") then
    return plegable(el, { "bloque", "bloque-codigo" }, "Código")
  end
  if el.classes:includes("resolucion") then
    return plegable(el, { "bloque", "bloque-resolucion" }, "Resolución")
  end

  for clase, rotulo in pairs(ROTULO) do
    if el.classes:includes(clase) then
      if CULTURALES[clase] and not tiene_fuentes(el.content) then
        error("bloques.lua: la caja «" .. clase .. "» necesita ::: fuentes con referencias verificables")
      end
      local contenido = pandoc.Inlines({ pandoc.Str(rotulo) })
      if clase == "clase-dato" then
        local codigo = el.attributes["clase"] or ""
        local nombre = CLASE_DATO[codigo]
        if nombre == nil then
          error("bloques.lua: clase de dato desconocida «" .. codigo .. "» (ADR-007)")
        end
        contenido:insert(pandoc.Str(" · " .. nombre))
        el.attributes["data-clase-dato"] = codigo
        el.attributes["clase"] = nil
      end
      local titulo = el.attributes["titulo"]
      if titulo ~= nil and titulo ~= "" then
        contenido:insert(pandoc.Str(" · "))
        contenido:extend(inlines_titulo(titulo))
      end
      local cabecera = pandoc.Div({ pandoc.Plain(contenido) }, pandoc.Attr("", { "bloque-titulo" }))
      local cuerpo = pandoc.Div(pandoc.List(el.content), pandoc.Attr("", { "bloque-cuerpo" }))
      el.attributes["titulo"] = nil
      el.content = { cabecera, cuerpo }
      el.classes:insert("bloque")
      el.classes:insert("bloque-" .. clase)
      if CULTURALES[clase] then el.classes:insert("bloque-cultural") end
      el.attributes["data-fim-bloque"] = clase
      return el
    end
  end
  return nil
end

return { { Div = Div } }
