-- temario.lua: dedicaciones leídas de temario.toml, nunca tecleadas.
-- Código original de FIM (MIT).
--
--   {{< temario F01 antes >}}       → 30 min        (preparación antes de la sesión)
--   {{< temario F01 despues >}}     → 3 h 30 min    (trabajo posterior)
--   {{< temario F01 sesion >}}      → 4 h           (sesión presencial, descanso incluido)
--   {{< temario F00 autonomo >}}    → 3 h           (preparación autónoma F00)
--   {{< temario F05 modalidad >}}   → en grupo      (individual si grupo = false)
--   {{< temario F01 dedicacion >}}  → 30 min antes · 4 h presenciales · 3 h 30 min después
--                                     (F00: «3 h de preparación autónoma»)
--   {{< temario total antes|despues|sesion|autonomo|presencial|sesiones >}}
--   {{< temario grafico >}}         → figura SVG con el reparto de las horas
--
-- temario.toml es la fuente única de la distribución de tiempos; lo valida
-- scripts/comprobar_temario.py (240 min por sesión, 30 h autónomas). Pandoc no
-- trae lector de TOML: aquí se lee el subconjunto fijo que usa ese fichero
-- (bloques [[unidad]] con id, antes_minutos, despues_minutos y las listas
-- sesion/autonomo de { …, minutos = N }). tests/test_portada.py contrasta
-- estas cifras con tomllib. Cualquier dato ausente hace fallar el render.

local function error(msg)
  io.stderr:write("ERROR [fim] temario: " .. tostring(msg) .. "\n")
  os.exit(1)
end

local function raiz()
  if quarto and quarto.project and quarto.project.directory then return quarto.project.directory end
  return "."
end

local function suma_minutos(lista)
  local s = 0
  for m in lista:gmatch("minutos%s*=%s*(%d+)") do s = s + tonumber(m) end
  return s
end

local datos = nil
local function leer()
  if datos then return datos end
  local f = io.open(raiz() .. "/temario.toml", "r")
  if not f then error("no existe temario.toml en la raíz del proyecto") end
  local texto = f:read("a")
  f:close()
  texto = texto:gsub("#[^\n]*", "")  -- comentarios (el fichero no usa # dentro de cadenas)
  local horas = tonumber(texto:match("horas_autonomas%s*=%s*(%d+)"))
  if not horas then error("falta horas_autonomas en [bloque]") end
  datos = { unidades = {}, orden = {}, horas_autonomas = horas }
  local marcas = {}
  local pos = 1
  while true do
    local i, j = texto:find("[[unidad]]", pos, true)
    if not i then break end
    marcas[#marcas + 1] = { i, j }
    pos = j + 1
  end
  for k, m in ipairs(marcas) do
    local bloque = texto:sub(m[2] + 1, (marcas[k + 1] and marcas[k + 1][1] - 1) or #texto)
    local id = bloque:match('id%s*=%s*"([^"]+)"')
    if not id then error("hay un [[unidad]] sin id") end
    local u = {
      antes = tonumber(bloque:match("antes_minutos%s*=%s*(%d+)")) or 0,
      despues = tonumber(bloque:match("despues_minutos%s*=%s*(%d+)")) or 0,
      sesion = suma_minutos(bloque:match("sesion%s*=%s*(%b[])") or ""),
      autonomo = suma_minutos(bloque:match("autonomo%s*=%s*(%b[])") or ""),
      grupo = bloque:match("grupo%s*=%s*(%a+)"),
    }
    if u.grupo ~= "true" and u.grupo ~= "false" then error(id .. ": falta grupo = true|false") end
    datos.unidades[id] = u
    datos.orden[#datos.orden + 1] = id
  end
  if #datos.orden == 0 then error("temario.toml no tiene unidades") end
  local t = { antes = 0, despues = 0, sesion = 0, autonomo = 0, sesiones = 0 }
  for _, id in ipairs(datos.orden) do
    local u = datos.unidades[id]
    t.antes, t.despues, t.sesion = t.antes + u.antes, t.despues + u.despues, t.sesion + u.sesion
    t.autonomo = t.autonomo + u.autonomo + u.antes + u.despues
    if u.sesion > 0 then t.sesiones = t.sesiones + 1 end
  end
  t.presencial = t.sesion
  if t.autonomo ~= horas * 60 then
    error("el trabajo autónomo suma " .. t.autonomo .. " min y no " .. horas .. " h (revisa temario.toml)")
  end
  datos.total = t
  return datos
end

-- 210 → «3 h 30 min»; 30 → «30 min»; 1800 → «30 h».
local function duracion(min)
  min = math.floor(min + 0.5)
  local h, m = math.floor(min / 60), min % 60
  if h == 0 then return m .. "\u{00A0}min" end
  if m == 0 then return h .. "\u{00A0}h" end
  return h .. "\u{00A0}h " .. m .. "\u{00A0}min"
end

local CAMPOS = { antes = true, despues = true, sesion = true, autonomo = true }

local function escapar(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- Figura: barra de 50 h dividida en presencial, F00, antes y después.
local function grafico()
  local d = leer()
  local t = d.total
  local f00 = 0
  for _, id in ipairs(d.orden) do f00 = f00 + d.unidades[id].autonomo end
  local partes = {
    { "Presencial", t.presencial, "fim-temario-presencial",
      t.sesiones .. " sesiones de " .. duracion(t.sesion / math.max(t.sesiones, 1)) .. ", descanso incluido" },
    { "F00", f00, "fim-temario-f00", "preparación autónoma" },
    { "Antes", t.antes, "fim-temario-antes", t.sesiones .. " × " .. duracion(t.antes / math.max(t.sesiones, 1)) .. " antes de cada sesión" },
    { "Después", t.despues, "fim-temario-despues", "trabajo posterior de F01–F05" },
  }
  local total = t.presencial + t.autonomo
  local x0, ancho, y, alto = 10, 380, 48, 34
  local svg = { '<svg class="fim-fig fim-fig-temario" id="fim-temario" viewBox="0 0 400 324" role="img"' ..
    ' aria-labelledby="fim-temario-titulo fim-temario-desc" data-fim-figura="fim-temario">',
    '<title id="fim-temario-titulo">Reparto de las ' .. escapar(duracion(total)) .. ' del bloque</title>' }
  local desc = { "Barra horizontal con las " .. duracion(total) .. " del bloque, de izquierda a derecha:" }
  for i, p in ipairs(partes) do desc[#desc + 1] = " " .. i .. ") " .. p[1] .. ", " .. duracion(p[2]) .. ", " .. p[4] .. ";" end
  desc[#desc + 1] = " las tres últimas suman las " .. duracion(t.autonomo) .. " de trabajo autónomo."
  svg[#svg + 1] = '<desc id="fim-temario-desc">' .. escapar(table.concat(desc)) .. "</desc>"
  local x = x0
  local inicio_autonomo
  local estrecho_previo, bajar = false, false
  for i, p in ipairs(partes) do
    local w = ancho * p[2] / total
    if i == 2 then inicio_autonomo = x end
    svg[#svg + 1] = string.format('<rect class="%s" x="%.2f" y="%d" width="%.2f" height="%d"/>', p[3], x, y, w, alto)
    -- Dos segmentos estrechos seguidos: el segundo número baja una línea.
    estrecho_previo, bajar = (w < 30), (w < 30 and estrecho_previo)
    svg[#svg + 1] = string.format('<text class="fim-fig-nota" x="%.2f" y="%d" text-anchor="middle">%d</text>',
      x + w / 2, y + alto + (bajar and 40 or 20), i)
    x = x + w
  end
  -- Llave sobre el trabajo autónomo.
  svg[#svg + 1] = string.format('<path class="fim-fig-cota" d="M%.2f,%d V%d H%.2f V%d"/>',
    inicio_autonomo, y - 6, y - 16, x0 + ancho, y - 6)
  svg[#svg + 1] = string.format('<text x="%.2f" y="%d" text-anchor="middle" style="font-weight:700">%s autónomas</text>',
    (inicio_autonomo + x0 + ancho) / 2, y - 22, escapar(duracion(t.autonomo)))
  svg[#svg + 1] = string.format('<text x="%.2f" y="%d" text-anchor="middle" style="font-weight:700">%s</text>',
    x0 + ancho * t.presencial / total / 2, y - 22, escapar(duracion(t.presencial)))
  -- Leyenda numerada (el número enlaza barra y texto sin depender del color).
  for i, p in ipairs(partes) do
    local yy = y + alto + 70 + (i - 1) * 48
    svg[#svg + 1] = string.format('<rect class="%s" x="10" y="%d" width="18" height="18"/>', p[3], yy - 14)
    svg[#svg + 1] = string.format('<text x="36" y="%d"><tspan style="font-weight:700">%d %s · %s</tspan></text>',
      yy, i, escapar(p[1]), escapar(duracion(p[2])))
    svg[#svg + 1] = string.format('<text class="fim-fig-nota" x="36" y="%d">%s</text>', yy + 21, escapar(p[4]))
  end
  svg[#svg + 1] = "</svg>"
  return table.concat(svg, "\n")
end

local function texto_campo(args)
  local a, b = pandoc.utils.stringify(args[1] or ""), pandoc.utils.stringify(args[2] or "")
  local d = leer()
  if b == "modalidad" then
    local u = d.unidades[a]
    if not u then error("unidad desconocida «" .. a .. "»") end
    return u.grupo == "true" and "en grupo" or "individual"
  end
  if b == "dedicacion" then
    local u = d.unidades[a]
    if not u then error("unidad desconocida «" .. a .. "»") end
    if u.sesion == 0 then return duracion(u.autonomo) .. " de preparación autónoma" end
    return duracion(u.antes) .. " antes · " .. duracion(u.sesion) .. " presenciales · " .. duracion(u.despues) .. " después"
  end
  if a == "total" then
    if not (CAMPOS[b] or b == "presencial" or b == "sesiones") then error("campo total no válido «" .. b .. "»") end
    if b == "sesiones" then return tostring(d.total.sesiones) end
    return duracion(d.total[b])
  end
  local u = d.unidades[a]
  if not u then error("unidad desconocida «" .. a .. "» (uso {{< temario F01 antes >}})") end
  if not CAMPOS[b] then error("campo no válido «" .. b .. "» (antes, despues, sesion o autonomo)") end
  if u[b] == 0 then error(a .. " no tiene «" .. b .. "» en temario.toml") end
  return duracion(u[b])
end

return {
  ["temario"] = function(args)
    if pandoc.utils.stringify(args[1] or "") == "grafico" then
      if quarto.doc.is_format("html") then return pandoc.RawBlock("html", grafico()) end
      local d = leer()
      return pandoc.Para({ pandoc.Str("Reparto: " .. duracion(d.total.presencial) .. " presenciales y " ..
        duracion(d.total.autonomo) .. " autónomas.") })
    end
    return pandoc.Str(texto_campo(args))
  end,
}
