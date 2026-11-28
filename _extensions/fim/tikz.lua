-- tikz.lua: inserta en línea una figura TikZ ya compilada (ADR-014).
-- Código original de FIM (MIT). Contrato en _extensions/fim/README.md, «Figuras».
--
--   {{< tikz nombre titulo="…" desc="…" >}}
--
-- Lee assets/figures/tikz/<nombre>.svg, que genera scripts/compilar_tikz.py con
-- fondo transparente, colores var(--fim-fig-*) e ids con prefijo propio. Al ir
-- en línea hereda los tokens del tema claro u oscuro de la página. Una <img>
-- no podría: un SVG externo no ve el CSS del libro. El shortcode pone él mismo
-- role, título y descripción (figura.lua no ve su salida); el resto del
-- contrato lo garantiza compilar_tikz.py --comprobar. Cada figura TikZ se
-- inserta una sola vez por página (sus ids son fijos).

local function error(msg)
  io.stderr:write("ERROR tikz: " .. msg .. "\n")
  os.exit(1)
end

local function raiz()
  if quarto and quarto.project and quarto.project.directory then
    return quarto.project.directory
  end
  return "."
end

local function escapar(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end

local function texto(v)
  if v == nil then return nil end
  local s = pandoc.utils.stringify(v)
  if s:match("^%s*$") then return nil end
  return s
end

return {
  ["tikz"] = function(args, kwargs)
    local nombre = texto(args[1])
    if not nombre or not nombre:match("^[%w%-]+$") then
      error("uso {{< tikz nombre titulo=\"…\" desc=\"…\" >}} (nombre con letras, cifras y guiones)")
    end
    local titulo, desc = texto(kwargs["titulo"]), texto(kwargs["desc"])
    if not titulo then error(nombre .. ": falta titulo=\"…\"") end
    if not desc then error(nombre .. ": falta desc=\"…\" (descripción textual completa)") end

    local ruta = raiz() .. "/assets/figures/tikz/" .. nombre .. ".svg"
    local f = io.open(ruta, "r")
    if not f then error("no existe " .. ruta .. " (compila con python3 scripts/compilar_tikz.py)") end
    local svg = f:read("a")
    f:close()

    if not quarto.doc.is_format("html") then
      return pandoc.Para({ pandoc.Emph({ pandoc.Str(titulo .. ". ") }), pandoc.Str(desc) })
    end

    svg = svg:gsub("^%s*<%?xml.-%?>%s*", "")
    local ini, fin = svg:find("<svg[^>]*>")
    if not ini then error(ruta .. " no contiene un <svg>") end
    if svg:sub(ini, fin):find("%sclass%s*=") then error(ruta .. ": el <svg> generado no debe traer class") end
    -- Ancho máximo: 1,8 px por punto TeX, de modo que el texto de 12 pt no pase
    -- de unos 22 px en escritorio; en móvil la figura se ajusta a la columna.
    local vb = svg:sub(ini, fin):match('viewBox="([^"]*)"')
    local ancho = vb and tonumber(select(3, vb:match("([-%d.]+)%s+([-%d.]+)%s+([%d.]+)")))
    if not ancho then error(ruta .. ": el <svg> no tiene un viewBox válido") end
    local id = "fimtk-" .. nombre
    local apertura = svg:sub(ini, fin):gsub("^<svg", '<svg class="fim-fig fim-fig-tikz" id="' .. id .. '" data-fim-figura="' .. id ..
      '" role="img" aria-labelledby="' .. id .. "-titulo " .. id .. '-desc" style="max-width:' ..
      string.format("%.0f", ancho * 1.8) .. 'px"', 1)
    local html = svg:sub(1, ini - 1) .. apertura ..
      '<title id="' .. id .. '-titulo">' .. escapar(titulo) .. "</title>" ..
      '<desc id="' .. id .. '-desc">' .. escapar(desc) .. "</desc>" ..
      svg:sub(fin + 1)
    return pandoc.RawBlock("html", html)
  end,
}
