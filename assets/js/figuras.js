// Dos niveles de detalle en las figuras SVG de FIM (ADR-014). Código original
// de FIM (MIT). Lo carga _extensions/fim/figura.lua en las páginas con alguna
// <svg class="fim-fig" data-niveles="…">.
//
// Sin JavaScript se ve la vista técnica completa (todo visible). Con este
// módulo, cada figura recibe un grupo de dos botones (Conceptual · Técnica)
// con aria-pressed; la vista elegida se refleja en data-vista y el CSS oculta
// .fim-fig-tecnica o muestra .fim-fig-solo-conceptual. Sin dependencias.

export const VISTAS = Object.freeze({ conceptual: "Conceptual", tecnica: "Técnica" });

/** Vista con la que arranca la figura: la de data-niveles; si no es válida, técnica. */
export function vistaInicial(valor) {
  return valor === "conceptual" ? "conceptual" : "tecnica";
}

/** Aplica una vista a la figura y sincroniza los botones del grupo. */
export function aplicarVista(svg, grupo, vista) {
  const v = vistaInicial(vista);
  svg.setAttribute("data-vista", v);
  for (const b of grupo.children) {
    if (b.dataset && b.dataset.vista) b.setAttribute("aria-pressed", String(b.dataset.vista === v));
  }
  const aviso = grupo.querySelector?.(".fim-fig-vista-aviso");
  if (aviso) aviso.textContent = `Vista ${VISTAS[v].toLowerCase()}`;
  return v;
}

/** Monta el selector delante de la figura. Devuelve el grupo, o null si ya existía. */
export function montarNiveles(svg, doc = globalThis.document) {
  if (svg.getAttribute("data-fim-niveles-montado") === "1") return null;
  svg.setAttribute("data-fim-niveles-montado", "1");
  const idTitulo = (svg.getAttribute("aria-labelledby") || "").split(/\s+/)[0];
  const titulo = idTitulo ? doc.getElementById(idTitulo)?.textContent?.trim() : "";
  const grupo = doc.createElement("div");
  grupo.className = "fim-fig-vistas";
  grupo.setAttribute("role", "group");
  grupo.setAttribute("aria-label", titulo ? `Nivel de detalle: ${titulo}` : "Nivel de detalle de la figura");
  for (const [vista, rotulo] of Object.entries(VISTAS)) {
    const b = doc.createElement("button");
    b.type = "button";
    b.className = "fim-fig-vista";
    b.setAttribute("data-vista", vista);
    b.textContent = rotulo;
    b.addEventListener("click", () => aplicarVista(svg, grupo, vista));
    grupo.appendChild(b);
  }
  // Región viva discreta: anuncia el cambio a los lectores de pantalla.
  const aviso = doc.createElement("span");
  aviso.className = "fim-fig-vista-aviso visually-hidden";
  aviso.setAttribute("role", "status");
  aviso.setAttribute("aria-live", "polite");
  grupo.appendChild(aviso);
  svg.parentNode.insertBefore(grupo, svg);
  aplicarVista(svg, grupo, vistaInicial(svg.getAttribute("data-niveles")));
  aviso.textContent = "";
  return grupo;
}

/** Monta todas las figuras con niveles del documento. */
export function montarTodas(doc = globalThis.document) {
  return [...doc.querySelectorAll("svg.fim-fig[data-niveles]")].map((s) => montarNiveles(s, doc)).filter(Boolean);
}

if (typeof document !== "undefined" && typeof window !== "undefined") {
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", () => montarTodas());
  else montarTodas();
}
