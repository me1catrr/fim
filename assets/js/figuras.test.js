// Pruebas de assets/js/figuras.js (vista conceptual / técnica). Código original
// de FIM (MIT). DOM falso de assets/js/test/dom-falso.js; el navegador real lo
// prueba scripts/revisar_componentes.mjs sobre la página de pruebas.
import test from "node:test";
import assert from "node:assert/strict";
import { DocumentoFalso } from "./test/dom-falso.js";
import { VISTAS, vistaInicial, aplicarVista, montarNiveles, montarTodas } from "./figuras.js";

function figura(doc, niveles = "conceptual") {
  const contenedor = doc.createElement("figure");
  const svg = doc.createElement("svg");
  svg.className = "fim-fig";
  if (niveles !== null) svg.setAttribute("data-niveles", niveles);
  svg.setAttribute("aria-labelledby", "f-t f-d");
  const t = doc.createElement("title");
  t.setAttribute("id", "f-t");
  t.textContent = "Voladizo con carga en el extremo";
  svg.appendChild(t);
  contenedor.appendChild(svg);
  doc.body.appendChild(contenedor);
  return { contenedor, svg };
}

const botones = (grupo) => grupo.children.filter((c) => c.className === "fim-fig-vista");
const pulsados = (grupo) => botones(grupo).map((b) => b.getAttribute("aria-pressed"));

test("vistaInicial: solo «conceptual» cambia el arranque; lo demás es técnica", () => {
  assert.equal(vistaInicial("conceptual"), "conceptual");
  for (const v of ["tecnica", "", null, undefined, "otra"]) assert.equal(vistaInicial(v), "tecnica");
});

test("montarNiveles: dos botones con nombre, grupo etiquetado y región viva", () => {
  const doc = new DocumentoFalso();
  const { contenedor, svg } = figura(doc);
  const grupo = montarNiveles(svg, doc);
  assert.equal(contenedor.children[0], grupo, "el selector va delante de la figura");
  assert.equal(grupo.getAttribute("role"), "group");
  assert.match(grupo.getAttribute("aria-label"), /Voladizo con carga/);
  assert.deepEqual(botones(grupo).map((b) => b.textContent), Object.values(VISTAS));
  assert.ok(botones(grupo).every((b) => b.type === "button"));
  const aviso = grupo.querySelector(".fim-fig-vista-aviso");
  assert.equal(aviso.getAttribute("aria-live"), "polite");
  assert.equal(aviso.textContent, "", "no anuncia nada al cargar la página");
});

test("arranca en la vista de data-niveles y alterna con los botones", () => {
  const doc = new DocumentoFalso();
  const { svg } = figura(doc, "conceptual");
  const grupo = montarNiveles(svg, doc);
  assert.equal(svg.getAttribute("data-vista"), "conceptual");
  assert.deepEqual(pulsados(grupo), ["true", "false"]);
  botones(grupo)[1].click();
  assert.equal(svg.getAttribute("data-vista"), "tecnica");
  assert.deepEqual(pulsados(grupo), ["false", "true"]);
  assert.equal(grupo.querySelector(".fim-fig-vista-aviso").textContent, "Vista técnica");
  botones(grupo)[0].click();
  assert.equal(svg.getAttribute("data-vista"), "conceptual");
});

test("data-niveles=\"tecnica\" arranca en técnica", () => {
  const doc = new DocumentoFalso();
  const { svg } = figura(doc, "tecnica");
  const grupo = montarNiveles(svg, doc);
  assert.equal(svg.getAttribute("data-vista"), "tecnica");
  assert.deepEqual(pulsados(grupo), ["false", "true"]);
});

test("montar dos veces no duplica el selector", () => {
  const doc = new DocumentoFalso();
  const { contenedor, svg } = figura(doc);
  montarNiveles(svg, doc);
  assert.equal(montarNiveles(svg, doc), null);
  assert.equal(contenedor.children.filter((c) => c.className === "fim-fig-vistas").length, 1);
});

test("una vista desconocida se trata como técnica (todo visible)", () => {
  const doc = new DocumentoFalso();
  const { svg } = figura(doc);
  const grupo = montarNiveles(svg, doc);
  assert.equal(aplicarVista(svg, grupo, "inventada"), "tecnica");
  assert.equal(svg.getAttribute("data-vista"), "tecnica");
});

test("montarTodas recorre las figuras que devuelve el selector", () => {
  const doc = new DocumentoFalso();
  const a = figura(doc).svg;
  const b = figura(doc, "tecnica").svg;
  const docConSelector = Object.assign(Object.create(doc), {
    createElement: (t) => doc.createElement(t),
    getElementById: (id) => doc.getElementById(id),
    querySelectorAll: (s) => (s === "svg.fim-fig[data-niveles]" ? [a, b] : []),
  });
  assert.equal(montarTodas(docConSelector).length, 2);
  assert.equal(montarTodas(docConSelector).length, 0, "la segunda vez no monta nada");
});
