# ADR-013 · Bibliotecas web del runtime de Quarto desde CDN

- **Estado:** Aceptada (2026-11-28), por decisión del profesor durante la
  integración de la oleada 1.

## Contexto

El interactivo P01 de F01 (tensor y círculos de Mohr) usa Observable JS con
`execute.enabled: false` (ADR-002). La línea F01 comprobó que OJS funciona en
esas condiciones. El verificador técnico detectó después que el runtime de
Quarto carga varias bibliotecas desde `cdn.jsdelivr.net` la primera vez que
se usan:

- Observable Plot;
- Observable Inputs;
- d3;
- htl, marked y highlight.js.

Sin conexión a Internet, los interactivos OJS no funcionan. MathJax ya se
cargaba desde el mismo CDN en todo el libro.

## Decisión

- **Se acepta** que el libro cargue desde CDN las bibliotecas que gestiona el
  propio runtime de Quarto: OJS y sus dependencias, y MathJax con sus
  fuentes matemáticas (`@mathjax/…`). Incluye el
  *polyfill* que Quarto añade junto a MathJax
  (`cdnjs.cloudflare.com/polyfill/`).
- **Versiones:** las fija la versión de Quarto (`_versiones.yml`); FIM no
  las cambia a mano.
- **Condición obligatoria:** toda página con un interactivo sigue siendo útil
  sin JavaScript y sin red. Por ejemplo, P01 tiene una tabla equivalente.
- **Código propio:** los módulos de `assets/js/` siguen sin dependencias
  externas; esta decisión no cubre bibliotecas añadidas por FIM.

## Alternativas consideradas

- **Servir las bibliotecas desde el libro.** Permite el uso sin conexión y
  evita conexiones externas. A cambio, obliga a copiar, versionar y
  actualizar código de terceros, con su licencia, y a hacerlo también con
  MathJax para que tenga sentido. Se descarta por ahora.

## Consecuencias

- Las páginas con OJS necesitan red para el interactivo. El texto, las
  fórmulas renderizadas por MathJax, si hay red, y las alternativas
  textuales no dependen del interactivo.
- El verificador técnico sigue listando los recursos externos de cada
  página: los de este tipo son un aviso conocido; cualquier otro, un
  hallazgo.
- **Queda fuera de esta decisión** cualquier fuente remota. El tema Cosmo
  pedía Source Sans Pro a `fonts.googleapis.com`, en contra de la regla de
  `AGENTS.md` «tipografía del sistema, sin fuentes remotas». Se desactiva con
  `$web-font-path: false` en los dos temas, y `revisar_componentes.mjs`
  falla si aparece cualquier recurso externo no admitido.

## Criterios de revisión

- Se revisa si el libro debe usarse sin conexión, por ejemplo en un aula sin
  red o en una copia descargada.
- También se revisa si se exige que el sitio no haga ninguna conexión
  externa, o si cambia el CDN que usa Quarto.
