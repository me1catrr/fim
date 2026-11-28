-- =============================================================================
-- estado_capitulo.lua: recuadro con los DOS estados independientes de un capítulo.
--
-- Adaptado de resistencia@3b2d487, scripts/lua/version_tema.lua
-- (MIT, © 2026 Rafael Castro Triguero). Cambios en FIM: separa el estado
-- científico y editorial (lo asigna una persona en _versiones.yml) del estado de
-- comprobación informática (lo genera CI en _estado-informatico.json). Ninguna
-- prueba automática eleva el estado científico. Registro en
-- planificacion/procedencia.md.
--
-- Página:   capitulo-id: F04
-- Proyecto: versiones: { F04: { version: "0.1", estado: borrador-ia,
--                               revision: "2026-12-01 · R. Castro" } }
-- Falla de forma visible si falta la entrada o el estado no es válido.
-- =============================================================================

-- Quarto registra los errores de filtros y shortcodes pero termina el render con
-- éxito; en FIM un contrato mal formado debe impedir publicar: se sale con código 1.
local function error(msg)
  io.stderr:write("ERROR [fim] " .. tostring(msg) .. "\n")
  os.exit(1)
end

local ESTADO_CIENTIFICO = {
  ["borrador-ia"] = "Borrador generado con IA · pendiente de revisión del profesorado",
  ["revision-cientifica"] = "En revisión científica",
  ["revision-computacional"] = "En revisión computacional",
  ["revision-tecnologica"] = "En revisión tecnológica",
  ["aprobado-docente"] = "Aprobado por el profesor",
}

local COMPROBACIONES = {
  { "render", "render" },
  { "tests", "pruebas unitarias" },
  { "datos", "integridad de datos" },
  { "accesibilidad", "accesibilidad" },
  { "navegador", "navegador" },
}

local function txt(x)
  if x == nil then return "" end
  return pandoc.utils.stringify(x)
end

local function es_html()
  return FORMAT == "html" or (FORMAT ~= nil and FORMAT:match("^html") ~= nil)
end

local function dir_documento()
  local f = quarto and quarto.doc and quarto.doc.input_file or nil
  if f == nil then return nil end
  return f:match("^(.*)[/\\][^/\\]+$")
end

local function git(args)
  local ok, salida = pcall(pandoc.pipe, "git", args, "")
  if not ok then return nil end
  return (salida:gsub("%s+$", ""))
end

local function fecha_git()
  local d = dir_documento()
  if d == nil then return "fecha no disponible" end
  local f = git({ "-C", d, "log", "-1", "--format=%cs", "--", d })
  if f == nil or f == "" then return "pendiente de primer commit" end
  return f
end

-- Estado informático: JSON generado por CI; si no existe, «sin comprobar».
local function estado_informatico(id)
  local base = (quarto and quarto.project and quarto.project.directory) or "."
  local f = io.open(base .. "/_estado-informatico.json", "r")
  if f == nil then return nil end
  local ok, datos = pcall(pandoc.json.decode, f:read("*a"), false)
  f:close()
  if not ok or type(datos) ~= "table" then return nil end
  return datos[id]
end

local function Pandoc(doc)
  if not es_html() then return nil end
  local id = txt(doc.meta["capitulo-id"])
  if id == "" then return nil end

  local v = doc.meta.versiones and doc.meta.versiones[id]
  if v == nil then
    error("estado_capitulo.lua: falta la entrada «" .. id .. "» en _versiones.yml")
  end
  local estado = txt(v.estado)
  if ESTADO_CIENTIFICO[estado] == nil then
    error("estado_capitulo.lua: estado no válido «" .. estado .. "» en «" .. id .. "»")
  end
  local revision = txt(v.revision)

  local linea1 = pandoc.List({
    pandoc.Strong({ pandoc.Str(id) }),
    pandoc.Str(" · versión " .. txt(v.version) .. " · "),
    pandoc.Span({ pandoc.Str("Estado científico y editorial: " .. ESTADO_CIENTIFICO[estado]) },
      pandoc.Attr("", { "estado-cientifico" }, { ["data-estado"] = estado })),
  })
  local linea2 = pandoc.List({ pandoc.Str("Última modificación en git: " .. fecha_git()) })
  if revision ~= "" then linea2:insert(pandoc.Str(" · revisión: " .. revision)) end

  local info = estado_informatico(id)
  local partes = {}
  for _, c in ipairs(COMPROBACIONES) do
    local r = info and info[c[1]] or nil
    local etiqueta = (r == "ok") and "superada" or ((r == "fallo") and "con fallos" or "sin comprobar")
    partes[#partes + 1] = c[2] .. ": " .. etiqueta
  end
  local linea3 = pandoc.List({
    pandoc.Span({ pandoc.Str("Comprobación informática (automática) — " .. table.concat(partes, " · ") .. ".") },
      pandoc.Attr("", { "estado-informatico" })),
  })
  local nota = pandoc.Emph({ pandoc.Str(
    "Superar las comprobaciones automáticas no valida la formulación mecánica: solo el profesor aprueba el contenido.") })

  local bloques = pandoc.List({ pandoc.Para(linea1), pandoc.Para(linea2), pandoc.Para(linea3), pandoc.Para({ nota }) })
  table.insert(doc.blocks, 1, pandoc.Div(bloques,
    pandoc.Attr("", { "estado-capitulo", "estado-" .. estado }, { role = "note", ["data-fim-estado"] = id })))
  return doc
end

return { { Pandoc = Pandoc } }
