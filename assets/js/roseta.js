// Roseta de E01 interactiva (ADR-014): el alumnado gira la roseta y ve las
// lecturas. Código original de FIM (MIT). Lo carga _extensions/fim/figura.lua en
// las páginas con <svg class="fim-fig" data-fim-interactivo="roseta">.
//
// Sin JavaScript, la figura muestra la roseta en ψ = 0 con las lecturas de E01
// (rellenadas en el render desde data/referencia/f01.json). Con este módulo:
// un control deslizante de ψ (teclado incluido), «Volver a ψ = 0°», la dirección
// principal opcional, la curva ε(θ) y una región viva con las lecturas. Los
// cálculos están en roseta-core.js (probados contra f01.json).

import {
  estadoDesdeValores, lecturas, principalesPlano, limitarGiro, anguloEnSemiperiodo, puntoEnDireccion, arco,
  transformacionGiro, curvaDeformacion, escalaCurva, textoLecturas, textoMicro, textoGrados,
  NOMBRES_GALGAS, ANGULOS_GALGAS, PSI_MIN, PSI_MAX,
} from "./roseta-core.js";

const SVGNS = "http://www.w3.org/2000/svg";
const num = (svg, clave) => Number(svg.getAttribute(clave));

function crearSvg(doc, tag, attrs = {}, texto) {
  const el = doc.createElementNS(SVGNS, tag);
  for (const [k, v] of Object.entries(attrs)) el.setAttribute(k, v);
  if (texto !== undefined) el.textContent = texto;
  return el;
}

/** Curva ε(θ) con las lecturas actuales; se redibuja entera (es pequeña). */
function dibujarCurva(doc, curva, estado, psi, conPrincipal) {
  const caja = { x0: 62, x1: 378, y0: 30, y1: 160, ...escalaCurva(estado) };
  const c = curvaDeformacion(estado, caja);
  while (curva.lastChild && curva.lastChild.nodeName !== "desc") curva.removeChild(curva.lastChild);
  const g = (attrs) => crearSvg(doc, "g", attrs);
  const ejes = g({ class: "fim-fig-tenue" });
  ejes.append(
    crearSvg(doc, "path", { class: "fim-fig-tenue", d: `M${caja.x0},${caja.y0} V${caja.y1} H${caja.x1}` }),
    crearSvg(doc, "path", { class: "fim-fig-guia", d: `M${caja.x0},${c.y(0)} H${caja.x1}` }),
  );
  for (const t of [-90, -45, 0, 45, 90]) {
    ejes.append(crearSvg(doc, "text", { x: c.x(t), y: 186, "text-anchor": "middle", class: "fim-fig-nota" }, textoGrados(t)));
  }
  for (const e of [caja.emin, 0, caja.emax]) {
    ejes.append(crearSvg(doc, "text", { x: caja.x0 - 6, y: c.y(e) + 6, "text-anchor": "end", class: "fim-fig-nota" }, textoMicro(e).replace(" με", "")));
  }
  ejes.append(
    crearSvg(doc, "text", { x: caja.x0 + 8, y: 16, class: "fim-fig-nota" }, "ε (με)"),
    crearSvg(doc, "text", { x: 396, y: 152, "text-anchor": "end", class: "fim-fig-mat" }, "θ"),
  );
  curva.append(ejes, crearSvg(doc, "path", { class: "fim-fig-deformada", d: c.d }));
  if (conPrincipal) {
    const tp = principalesPlano(estado).thetaP;
    curva.append(
      crearSvg(doc, "path", { class: "fim-fig-guia", d: `M${c.x(tp)},${caja.y0} V${caja.y1}` }),
      crearSvg(doc, "text", { x: c.x(tp) + 6, y: caja.y1 - 8, class: "fim-fig-nota fim-fig-halo" }, "θp"),
    );
  }
  lecturas(estado, psi).forEach((e, k) => {
    const theta = anguloEnSemiperiodo(psi + ANGULOS_GALGAS[k]);
    // ±90° son la misma dirección: en el borde, el punto se dibuja en los dos extremos.
    for (const th of theta === -90 ? [-90, 90] : [theta]) {
      const x = c.x(th);
      const y = c.y(e);
      curva.append(
        crearSvg(doc, "circle", { cx: x, cy: y, r: 6, class: "fim-fig-punto" }),
        crearSvg(doc, "text", { x, y: y - 12, "text-anchor": "middle", class: "fim-fig-mat fim-fig-halo" }, NOMBRES_GALGAS[k]),
      );
    }
  });
}

/** Monta la roseta interactiva sobre su SVG. Devuelve el objeto de control. */
export function montarRoseta(svg, doc = globalThis.document) {
  if (svg.getAttribute("data-fim-roseta-montada") === "1") return null;
  svg.setAttribute("data-fim-roseta-montada", "1");
  svg.classList.add("fim-roseta-js");
  const estado = estadoDesdeValores(JSON.parse(svg.getAttribute("data-fim-valores") || "{}"));
  const cx = num(svg, "data-roseta-cx");
  const cy = num(svg, "data-roseta-cy");
  const rEtiqueta = num(svg, "data-roseta-r-etiqueta");
  const parte = (n) => svg.querySelector(`[data-roseta="${n}"]`);
  const id = svg.id || "roseta";

  // Controles (fuera del SVG, dentro de la figura).
  const caja = doc.createElement("div");
  caja.className = "fim-roseta-controles";
  caja.innerHTML = `
    <div class="fim-roseta-fila">
      <label for="${id}-psi">Giro de la roseta, ψ (de x̄ hacia ȳ)</label>
      <input id="${id}-psi" type="range" min="${PSI_MIN}" max="${PSI_MAX}" step="1" value="0">
      <output for="${id}-psi" class="fim-roseta-psi">0°</output>
    </div>
    <div class="fim-roseta-fila">
      <button type="button" class="ej-boton secundario fim-roseta-cero">Volver a ψ = 0°</button>
      <label class="fim-roseta-check"><input type="checkbox" class="fim-roseta-principal"> Mostrar la dirección principal ε₁</label>
    </div>
    <p class="fim-roseta-estado" role="status" aria-live="polite"></p>`;
  const curva = crearSvg(doc, "svg", { class: "fim-fig fim-roseta-curva", viewBox: "0 0 400 196", role: "img",
    "aria-labelledby": `${id}-curva-t ${id}-curva-d` });
  curva.append(
    crearSvg(doc, "title", { id: `${id}-curva-t` }, "Lectura de una galga según su dirección θ"),
    crearSvg(doc, "desc", { id: `${id}-curva-d` },
      "Curva de la deformación normal ε(θ) entre −90° y 90°, medida de x̄ hacia ȳ: tiene su máximo ε1 en θp. Los puntos a, b y c son las lecturas actuales de las tres galgas, separadas 45°; −90° y 90° son la misma dirección, así que un punto en el borde aparece en los dos extremos."),
  );
  caja.append(curva);
  svg.after(caja);

  const control = caja.querySelector("input[type=range]");
  const salida = caja.querySelector("output");
  const casilla = caja.querySelector(".fim-roseta-principal");
  const estadoTxt = caja.querySelector(".fim-roseta-estado");

  function dibujar(psiPedido, anunciar) {
    const psi = limitarGiro(psiPedido);
    const lect = lecturas(estado, psi);
    control.value = String(psi);
    salida.textContent = textoGrados(psi);
    svg.setAttribute("data-psi", String(psi));
    parte("giro")?.setAttribute("transform", transformacionGiro(psi, cx, cy));
    NOMBRES_GALGAS.forEach((n, k) => {
      const [x, y] = puntoEnDireccion(cx, cy, rEtiqueta, psi + ANGULOS_GALGAS[k]);
      const et = parte(`etiqueta-${n}`);
      et?.setAttribute("x", x.toFixed(1));
      et?.setAttribute("y", (y + 7).toFixed(1));
      const l = parte(`lectura-${n}`);
      if (l) l.textContent = textoMicro(lect[k]).replace(" με", "");
    });
    const [x45, y45] = puntoEnDireccion(cx, cy, 46, psi + 22.5);
    parte("etiqueta-45")?.setAttribute("x", x45.toFixed(1));
    parte("etiqueta-45")?.setAttribute("y", (y45 + 6).toFixed(1));
    parte("arco-psi")?.setAttribute("d", arco(cx, cy, 60, 0, psi));
    const [xp, yp] = puntoEnDireccion(cx, cy, 76, psi / 2);
    const etPsi = parte("etiqueta-psi");
    if (etPsi) {
      etPsi.setAttribute("x", xp.toFixed(1));
      etPsi.setAttribute("y", (yp + 7).toFixed(1));
      // El valor de ψ siempre está en la leyenda; el rótulo del arco se oculta
      // si el arco es corto o si cae sobre una galga.
      const libre = ANGULOS_GALGAS.every((g) => Math.abs(psi / 2 - (psi + g)) >= 16);
      etPsi.setAttribute("visibility", libre ? "visible" : "hidden");
    }
    const psiTxt = parte("psi");
    if (psiTxt) psiTxt.textContent = textoGrados(psi).replace("°", "");
    const suma = parte("suma");
    if (suma) suma.textContent = textoMicro(lect[0] + lect[2]).replace(" με", "");
    const principal = parte("principal");
    if (principal) {
      principal.setAttribute("visibility", casilla.checked ? "visible" : "hidden");
      principal.setAttribute("transform", transformacionGiro(principalesPlano(estado).thetaP, cx, cy));
    }
    dibujarCurva(doc, curva, estado, psi, casilla.checked);
    if (anunciar) estadoTxt.textContent = textoLecturas(psi, lect);
  }

  control.addEventListener("input", () => dibujar(control.value, false));
  control.addEventListener("change", () => dibujar(control.value, true));
  caja.querySelector(".fim-roseta-cero").addEventListener("click", () => dibujar(0, true));
  casilla.addEventListener("change", () => dibujar(control.value, true));
  dibujar(0, false);
  return { dibujar, control, casilla, estado };
}

export function montarTodas(doc = globalThis.document) {
  return [...doc.querySelectorAll('svg.fim-fig[data-fim-interactivo="roseta"]')].map((s) => montarRoseta(s, doc)).filter(Boolean);
}

if (typeof document !== "undefined" && typeof window !== "undefined") {
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", () => montarTodas());
  else montarTodas();
}
