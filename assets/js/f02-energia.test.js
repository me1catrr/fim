// Pruebas de f02-energia.js (interactivos de F02).
// Contraste con data/referencia/f02.json, generado en Julia por
// code/julia/referencia/generar_f02.jl (ADR-002), y con casos cerrados a mano.
//
// Tolerancias (|a − b| ≤ atol + rtol·|b|): rtol = 1e-12 en las fórmulas
// directas (mismas operaciones que Julia salvo el orden de la suma) y una atol
// de 1e-12 × la escala del bloque para las componentes nulas por simetría.
// Código original de FIM (MIT).
import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import * as F from "./f02-energia.js";

const ref = JSON.parse(
  readFileSync(fileURLToPath(new URL("../../data/referencia/f02.json", import.meta.url)), "utf8"),
);
const b = ref.brazo_sin;

function cerca(a, e, { rtol = 1e-12, atol = 0 } = {}, msg = "") {
  const lim = atol + rtol * Math.abs(e);
  assert.ok(Math.abs(a - e) <= lim, `${msg}: ${a} frente a ${e} (tolerancia ${lim})`);
}

test("brazo en θ = 0: igual que Julia, derecho e izquierdo", () => {
  const d = F.datosBrazo(b);
  const { der, izq } = F.angulosBrazos(b.alpha_deg, 0);
  const rd = F.brazo(der, d), ri = F.brazo(izq, d);
  cerca(rd.delta * 1e3, b.der.delta_mm, {}, "δ der");
  cerca(rd.phi * 1e3, b.der.phi_mrad, {}, "φ der");
  cerca(rd.M / 1e3, b.der.M_kNm, {}, "M der");
  cerca(rd.V / 1e3, b.der.V_kN, {}, "V der");
  cerca(rd.N / 1e3, b.der.N_kN, {}, "N der");
  cerca(ri.delta * 1e3, b.izq.delta_mm, {}, "δ izq");
  cerca(ri.M / 1e3, b.izq.M_kNm, {}, "M izq");
  cerca(ri.N / 1e3, b.izq.N_kN, { rtol: 1e-12 }, "N izq");
});

test("barrido en θ: los nueve ángulos del JSON", () => {
  const d = F.datosBrazo(b);
  b.theta_deg.forEach((t, i) => {
    const { der, izq } = F.angulosBrazos(b.alpha_deg, t);
    const rd = F.brazo(der, d), ri = F.brazo(izq, d);
    const esc = { atol: 1e-12 * Math.abs(b.der_delta_mm[4]) };
    cerca(rd.delta * 1e3, b.der_delta_mm[i], esc, `δ der θ=${t}`);
    cerca(ri.delta * 1e3, b.izq_delta_mm[i], esc, `δ izq θ=${t}`);
    cerca(rd.M / 1e3, b.der_M_kNm[i], { atol: 1e-12 * 6 }, `M der θ=${t}`);
    cerca(rd.N / 1e3, b.der_N_kN[i], { atol: 1e-12 * 4 }, `N der θ=${t}`);
  });
});

test("solo pesos puntuales: resultados de ADR-012 §4 (B-22)", () => {
  const r = F.brazo(b.alpha_deg * Math.PI / 180, F.datosBrazo(b, { conPesoPropio: false }));
  cerca(r.delta * 1e3, b.solo_puntuales_delta_mm, {}, "δ");
  cerca(r.M, -4567.8, { rtol: 1e-5 }, "M (ADR-012, 5 cifras)");
});

test("casos cerrados: brazo horizontal y vertical", () => {
  const d = { L: 2, EI: 1e6, q: 0, P: [1000], a: [2] };
  const h = F.brazo(0, d);
  cerca(h.delta, 1000 * 8 / 3e6, {}, "PL³/3EI");
  cerca(h.M, -2000, {}, "M = −PL");
  assert.equal(h.N, -0);
  const v = F.brazo(Math.PI / 2, d);
  cerca(v.delta, 0, { atol: 1e-18 }, "vertical: sin flexión");
  cerca(v.N, -1000, {}, "vertical: compresión P");
  assert.throws(() => F.brazo(0, { ...d, a: [3] }), RangeError);
  assert.throws(() => F.brazo(0, { ...d, EI: 0 }), RangeError);
});

test("centro de gravedad: ejemplo del JSON, masa en G y errores", () => {
  const c = ref.cdg;
  const comps = c.m.map((m, i) => ({ m, eta: c.eta[i] }));
  const G = F.centroGravedad(comps);
  cerca(G.m, c.m_total, {}, "m total");
  cerca(G.eta, c.eta_G, {}, "η_G");
  cerca(F.centroGravedad([...comps, { m: 0.5, eta: G.eta }]).eta, c.eta_G_masa_en_G, {}, "masa en G");
  cerca(F.centroGravedad(comps.slice(0, 3)).eta, c.eta_G_sin_tubo, {}, "sin tubo");
  assert.throws(() => F.centroGravedad([]), RangeError);
  assert.throws(() => F.centroGravedad([{ m: -1, eta: 0 }]), RangeError);
  assert.throws(() => F.centroGravedad([{ m: 0, eta: 0 }]), RangeError);
});

test("par gravitatorio con el eje en el tubo: barrido en θ, caso lateral y tubo doble", () => {
  const c = ref.cdg;
  const comps = c.m.map((m, i) => ({ m, eta: c.eta[i] }));
  const G = F.centroGravedad(comps);
  const esc = { atol: 1e-14 * c.par_max_por_g };
  c.theta_deg.forEach((t, i) => {
    const th = (t * Math.PI) / 180;
    cerca(F.parPorG(G.m, 0, G.eta, c.e_g, th), c.par_por_g[i], esc, `ξ_G = 0, θ=${t}`);
    cerca(F.parPorG(G.m, c.xi_lateral, G.eta, c.e_g, th), c.par_lateral_por_g[i], esc, `lateral, θ=${t}`);
  });
  assert.equal(Math.abs(F.parPorG(G.m, 0, G.eta, c.e_g, 0)), 0, "nulo en θ = 0");
  cerca(F.parPorG(G.m, c.xi_lateral, G.eta, c.e_g, (c.theta_cero_lateral_deg * Math.PI) / 180), 0, esc, "cero desplazado");
  const doble = comps.map((x, i) => (i === 3 ? { ...x, m: 2 * x.m } : x));
  const Gd = F.centroGravedad(doble);
  cerca(Gd.eta, c.eta_G_tubo_doble, {}, "G con tubo doble");
  cerca(F.parPorG(Gd.m, 0, Gd.eta, c.e_g, Math.PI / 2), c.par_tubo_doble_por_g, {}, "el tubo en el eje no aporta par");
});

test("geometría del reflector: centroides de la línea y de la superficie", () => {
  const e = ref.e00;
  cerca(e.eta_area, 0.6 * e.W ** 2 / (16 * e.f), {}, "3h/5");
  assert.ok(e.eta_arco < e.eta_area, "el arco pesa más cerca del vértice que la superficie");
  cerca(e.s_sobre_W, e.s_arco / e.W, {}, "s/W");
});

test("formato con coma decimal y signo menos tipográfico", () => {
  assert.equal(F.fmt(-1.234, 2), "−1,23");
  assert.equal(F.fmt(-0.0001, 2), "0,00");
  assert.equal(F.fmt(NaN), "—");
});
