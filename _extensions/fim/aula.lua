-- Carga assets/js/aula.js en cada página HTML del libro: modo aula, plegado
-- de la hoja de ruta y «Sé hacer…» (marcas personales en el navegador).
-- La página sigue siendo útil sin JavaScript.

local function offset()
  if quarto and quarto.project and quarto.project.offset then return quarto.project.offset end
  return "."
end

return {
  {
    Pandoc = function(doc)
      if not quarto.doc.is_format("html") then return nil end
      quarto.doc.include_text("after-body",
        '<script type="module" src="' .. offset() .. '/assets/js/aula.js"></script>')
      return nil
    end,
  },
}
