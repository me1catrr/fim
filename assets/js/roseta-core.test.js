// Contraste de la roseta interactiva (assets/js/roseta-core.js) con
// data/referencia/f01.json, generado en Julia (code/julia/referencia/generar_f01.jl).
// Código original de FIM (MIT).
import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import {
  deformacionEnDireccion, lecturas, estadoGirado, principalesPlano, estadoDesdeValores, limitarGiro,
  anguloEnSemiperiodo, puntoEnDireccion, arco, transformacionGiro, curvaDeformacion, escalaCurva,
  textoLecturas, PSI_MIN, PSI_MAX,
} from "./roseta-core.js";
import { fmt } from "./tensiones-p01.js";

const ref = JSON.parse(readFileSync(fileURLToPath(new URL("../../data/referencia/f01.json", import.meta.url)), "utf8"));
const e01 = ref.e01;
// Lo que inyecta figura.lua con data-fim-datos="f01 e01": claves «e01.clave».
const valores = Object.fromEntries(Object.entries(e01).filter(([, v]) => typeof v === "number").map(([k, v]) => [`e01.${k}`, v]));
const estado = estadoDesdeValores(valores);
const cerca = (a, b, tol, msg) => assert.ok(Math.abs(a - b) <= tol, `${msg}: ${a} frente a ${b}`);

test("E01: el estado sale de las lecturas y coincide con el JSON (εx̄, εȳ, γ)", () => {
  cerca(estado.epsX, e01.eps_x_me, 1e-9, "εx̄");
  cerca(estado.epsY, e01.eps_y_me, 1e-9, "εȳ");
  cerca(estado.gammaXY, e01.gamma_xy_me, 1e-9, "γx̄ȳ");
});

test("ψ = 0: las lecturas son las de E01 (0°, 45°, 90°)", () => {
  const [a, b, c] = lecturas(estado, 0);
  cerca(a, e01.eps_a_me, 1e-9, "εa");
  cerca(b, e01.eps_b_me, 1e-9, "εb");
  cerca(c, e01.eps_c_me, 1e-9, "εc");
});

test("la dirección principal coincide con θp del JSON (material isótropo)", () => {
  cerca(principalesPlano(estado).thetaP, e01.theta_p_deg, 1e-9, "θp");
});

test("girando la roseta, la galga a lee el máximo en ψ = θp (búsqueda de 0,01° en 0,01°)", () => {
  let mejor = { psi: 0, a: -Infinity };
  for (let k = PSI_MIN * 100; k <= PSI_MAX * 100; k++) {
    const psi = k / 100;
    const a = deformacionEnDireccion(estado, psi);
    if (a > mejor.a) mejor = { psi, a };
  }
  cerca(mejor.psi, e01.theta_p_deg, 0.01, "ψ del máximo");
  cerca(mejor.a, principalesPlano(estado).e1, 1e-6, "lectura máxima = ε1");
});

test("invariantes al girar: εa + εc es la traza del plano y el radio de Mohr no cambia", () => {
  const traza = e01.eps_x_me + e01.eps_y_me;
  const r0 = principalesPlano(estado).radio;
  for (let psi = PSI_MIN; psi <= PSI_MAX; psi += 7) {
    const [a, , c] = lecturas(estado, psi);
    cerca(a + c, traza, 1e-9, `εa + εc con ψ = ${psi}`);
    cerca(principalesPlano(estadoGirado(estado, psi)).radio, r0, 1e-9, `radio con ψ = ${psi}`);
  }
});

test("estado girado: la dirección principal gira −ψ y el estado vuelve al original", () => {
  for (const psi of [-90, -45, -12, 0, 12, 30, 89]) {
    const g = estadoGirado(estado, psi);
    cerca(anguloEnSemiperiodo(principalesPlano(g).thetaP - (e01.theta_p_deg - psi)), 0, 1e-9, `θp' con ψ = ${psi}`);
    const [a] = lecturas(g, -psi);
    cerca(a, e01.eps_x_me, 1e-9, `vuelta a x̄ con ψ = ${psi}`);
  }
});

test("γ ingenieril: con γ = 0 y εx̄ = εȳ todas las direcciones leen lo mismo", () => {
  const iso = { epsX: 300, epsY: 300, gammaXY: 0 };
  for (const psi of [-60, 0, 33]) for (const l of lecturas(iso, psi)) cerca(l, 300, 1e-9, "isótropo");
  cerca(deformacionEnDireccion({ epsX: 0, epsY: 0, gammaXY: 200 }, 45), 100, 1e-9, "ε(45°) = γ/2");
});

test("datos ausentes o no numéricos: error claro", () => {
  assert.throws(() => estadoDesdeValores({}), /e01\.eps_a_me/);
  assert.throws(() => estadoDesdeValores({ "e01.eps_a_me": 1, "e01.eps_b_me": "2", "e01.eps_c_me": 3 }), /eps_b_me/);
});

test("giro: entero y acotado a [−90°, 90°]; valores no numéricos vuelven a 0", () => {
  assert.equal(limitarGiro("12.4"), 12);
  assert.equal(limitarGiro(-200), -90);
  assert.equal(limitarGiro(1e9), 90);
  assert.equal(limitarGiro("abc"), 0);
  assert.equal(anguloEnSemiperiodo(135), -45);
  assert.equal(anguloEnSemiperiodo(-90), -90);
  assert.equal(anguloEnSemiperiodo(90), -90);
});

test("geometría: ángulos de x̄ hacia +ȳ, antihorarios en pantalla (y hacia abajo)", () => {
  const [x, y] = puntoEnDireccion(200, 165, 100, 90);
  cerca(x, 200, 1e-9, "x a 90°");
  cerca(y, 65, 1e-9, "a 90° el punto sube en pantalla");
  assert.equal(arco(200, 165, 30, 0, 45), "M230,165 A30,30 0 0 0 221.21,143.79");
  assert.equal(arco(200, 165, 30, 0, -30), "M230,165 A30,30 0 0 1 225.98,180");
  assert.equal(arco(200, 165, 30, 10, 10), "");
  assert.equal(transformacionGiro(30, 200, 165), "rotate(-30 200 165)");
});

test("curva ε(θ): pasa por las lecturas y su escala contiene ε1, ε2 y 0", () => {
  const esc = escalaCurva(estado);
  const { e1, e2 } = principalesPlano(estado);
  assert.ok(esc.emin <= Math.min(e2, 0) && esc.emax >= e1 && esc.emin % 100 === 0 && esc.emax % 100 === 0);
  const caja = { x0: 50, x1: 370, y0: 20, y1: 150, ...esc };
  const curva = curvaDeformacion(estado, caja);
  assert.match(curva.d, /^M50,[\d.]+ L/);
  const yA = curva.y(e01.eps_a_me);
  assert.ok(curva.d.includes(`210,${Math.round(yA * 100) / 100}`), "θ = 0 está en x = 210 y da εa");
});

test("texto de las lecturas: coma decimal, signo menos tipográfico y με", () => {
  const t = textoLecturas(0, lecturas(estado, 0));
  const m = (x) => fmt(x, 0) + "\u00a0με";
  assert.equal(t, `ψ = 0°: εa = ${m(e01.eps_a_me)}, εb = ${m(e01.eps_b_me)}, εc = ${m(e01.eps_c_me)}; ` +
    `εa + εc = ${m(e01.eps_x_me + e01.eps_y_me)}.`);
  assert.match(t, /−\d/, "signo menos tipográfico");
  assert.doesNotMatch(t, /\d\.\d/, "sin punto decimal");
});
