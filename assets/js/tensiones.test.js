// Pruebas de tensiones.js y tensiones-p01.js (F01 · P01).
// Contraste con data/referencia/f01.json, generado en Julia por
// code/julia/referencia/generar_f01.jl (ADR-002), y con casos cerrados a mano.
//
// Tolerancias (|a − b| ≤ atol + rtol·|b|):
// - Fórmulas directas (Lamé, D, σ = Dε): rtol = 1e-12; las dos
//   implementaciones hacen las mismas operaciones salvo el orden.
// - Valores principales por Jacobi frente a eigen de Julia: rtol = 1e-10 y
//   atol = 1e-9 MPa (escala del problema ~1e2 MPa; Jacobi converge a ~1e-15
//   relativo, pero los valores nulos exigen una tolerancia absoluta).
// Código original de FIM (MIT).
import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import * as T from "./tensiones.js";
import * as P from "./tensiones-p01.js";

const ref = JSON.parse(
  readFileSync(fileURLToPath(new URL("../../data/referencia/f01.json", import.meta.url)), "utf8"),
);
const { E, nu } = ref.material;

function cerca(a, b, { rtol = 1e-12, atol = 0 } = {}, msg = "") {
  if (Array.isArray(a)) {
    assert.equal(a.length, b.length, `${msg}: longitud`);
    a.forEach((x, i) => cerca(x, b[i], { rtol, atol }, `${msg}[${i}]`));
    return;
  }
  const lim = atol + rtol * Math.abs(b);
  assert.ok(Math.abs(a - b) <= lim, `${msg}: ${a} frente a ${b} (tolerancia ${lim})`);
}

test("constantes elásticas y matrices D iguales a las de Julia", () => {
  const { lambda, mu } = T.constantesLame(E, nu);
  cerca(lambda / 1e9, ref.material.lambda_GPa, {}, "λ");
  cerca(mu / 1e9, ref.material.mu_GPa, {}, "μ");
  cerca(T.moduloVolumetrico(E, nu) / 1e9, ref.material.K_GPa, {}, "K");
  cerca(T.matrizConstitutiva("tension_plana", E, nu), ref.material.D_tension_plana, { atol: 1e-3 }, "D tp");
  cerca(T.matrizConstitutiva("deformacion_plana", E, nu), ref.material.D_deformacion_plana, { atol: 1e-3 }, "D dp");
});

test("datos no válidos: mensajes razonados", () => {
  assert.throws(() => T.constantesLame(E, 0.5), /fuera de/);
  assert.throws(() => T.constantesLame(-1, nu), /positivo/);
  assert.throws(() => T.constantesLame(0.3, 210e9), /intercambiado/);
  assert.throws(() => T.matrizConstitutiva("viga", E, nu), /no reconocido/);
  assert.throws(() => T.tensorEstadoPlano("tension_plana", [1, 2], E, nu), /εx, εy, γxy/);
  assert.throws(() => T.principales([[1, 2, 0], [0, 1, 0], [0, 0, 1]]), /simétrico/);
});

test("problema resuelto 1: σ del campo de desplazamientos (tensión plana)", () => {
  const e = ref.pr1.eps;
  const est = T.tensorEstadoPlano("tension_plana", [e[0][0], e[1][1], 2 * e[0][1]], E, nu);
  cerca(est.sigma, ref.pr1.sigma, { atol: 1e-6 }, "σ");
  cerca(T.densidadEnergia(est.sigma, est.eps), ref.pr1.W, { rtol: 1e-12 }, "W");
});

test("E01: roseta → tensiones, principales, Mohr y energía", () => {
  const r = T.deformacionesRosetaRectangular(ref.e01.eps_a_me * 1e-6, ref.e01.eps_b_me * 1e-6, ref.e01.eps_c_me * 1e-6);
  cerca([r.epsX / 1e-6, r.epsY / 1e-6, r.gammaXY / 1e-6],
    [ref.e01.eps_x_me, ref.e01.eps_y_me, ref.e01.gamma_xy_me], { rtol: 1e-12, atol: 1e-9 }, "roseta");
  const s = P.estadoPunto({ ex: ref.e01.eps_x_me, ey: ref.e01.eps_y_me, gxy: ref.e01.gamma_xy_me }, "tension_plana", E, nu);
  cerca(s.sigmaMPa.x, ref.e01.sigma_x_MPa, { atol: 1e-9 }, "σx");
  cerca(s.sigmaMPa.y, ref.e01.sigma_y_MPa, { atol: 1e-9 }, "σy");
  cerca(s.sigmaMPa.xy, ref.e01.tau_xy_MPa, { atol: 1e-9 }, "τxy");
  cerca(s.epsZMicro, ref.e01.eps_z_me, { atol: 1e-9 }, "εz");
  cerca(s.principalesMPa, ref.e01.principales_MPa, { rtol: 1e-10, atol: 1e-9 }, "principales");
  cerca(s.tauMaxMPa, ref.e01.tau_max_MPa, { rtol: 1e-10 }, "τmax");
  cerca(s.tauPlanoMPa, ref.e01.radio_plano_MPa, { rtol: 1e-12 }, "radio del plano");
  cerca(s.thetaPDeg, ref.e01.theta_p_deg, { rtol: 1e-12 }, "θp");
  cerca(s.W, ref.e01.W, { rtol: 1e-12 }, "W");
  cerca(s.trescaMPa, ref.e01.tresca_MPa, { rtol: 1e-10 }, "Tresca");
  assert.ok(s.trescaMPa < ref.material.fy_MPa, "el punto de E01 está en régimen elástico");
  assert.equal(s.tauMaxFueraDelPlano, false, "σ1 y σ3 de signo contrario: τmax en el plano");
  // Deformación plana del mismo punto
  const d = P.estadoPunto({ ex: ref.e01.eps_x_me, ey: ref.e01.eps_y_me, gxy: ref.e01.gamma_xy_me }, "deformacion_plana", E, nu);
  cerca(d.sigmaMPa.z, ref.e01.dp_sigma_z_MPa, { atol: 1e-9 }, "σz dp");
  cerca(d.principalesMPa, ref.e01.dp_principales_MPa, { rtol: 1e-10, atol: 1e-9 }, "principales dp");
});

test("P01, caso de la predicción: biaxial igual, τmax fuera del plano en tensión plana", () => {
  const e0 = ref.p01.eps0_me;
  const tp = P.estadoPunto({ ex: e0, ey: e0, gxy: 0 }, "tension_plana", E, nu);
  cerca(tp.principalesMPa, ref.p01.tp_principales_MPa, { rtol: 1e-10, atol: 1e-9 }, "principales tp");
  cerca(tp.tauMaxMPa, ref.p01.tp_tau_max_MPa, { rtol: 1e-10 }, "τmax tp");
  cerca(tp.epsZMicro, ref.p01.tp_eps_z_me, { atol: 1e-9 }, "εz tp");
  assert.ok(tp.tauPlanoMPa < 1e-9, "el círculo del plano x–y se reduce a un punto");
  assert.equal(tp.tauMaxFueraDelPlano, true);
  // A mano: σ = E ε0 / (1 − ν) y τmax = σ/2
  cerca(tp.sigmaMPa.x, (E * e0 * 1e-6) / (1 - nu) / 1e6, { rtol: 1e-12 }, "σ a mano");
  const dp = P.estadoPunto({ ex: e0, ey: e0, gxy: 0 }, "deformacion_plana", E, nu);
  cerca(dp.sigmaMPa.z, ref.p01.dp_sigma_z_MPa, { rtol: 1e-12 }, "σz dp");
  cerca(dp.tauMaxMPa, ref.p01.dp_tau_max_MPa, { rtol: 1e-10 }, "τmax dp");
  assert.equal(dp.tauMaxFueraDelPlano, true);
});

test("P01, aviso de rango elástico: Tresca frente a fy", () => {
  const fy = ref.material.fy_MPa;
  const e01 = P.estadoPunto({ ex: ref.e01.eps_x_me, ey: ref.e01.eps_y_me, gxy: ref.e01.gamma_xy_me }, "tension_plana", E, nu);
  assert.equal(P.fueraDeRangoElastico(e01, fy), false, "E01 está en régimen elástico");
  // Extremo de los deslizadores: εx̄ = 1000 με, εȳ = −1000 με, γ = 0.
  // A mano, en tensión plana: σx̄ = −σȳ = E·ε/(1 + ν) ≈ 161,5 MPa; σ1 − σ3 ≈ 323 MPa > fy.
  const ext = P.estadoPunto({ ex: 1000, ey: -1000, gxy: 0 }, "tension_plana", E, nu);
  cerca(ext.trescaMPa, (2 * E * 1000e-6) / (1 + nu) / 1e6, { rtol: 1e-10 }, "Tresca a mano");
  assert.equal(P.fueraDeRangoElastico(ext, fy), true, "debe avisar");
  assert.throws(() => P.fueraDeRangoElastico(ext, 0), /positivo/);
});

test("Jacobi: tensor común de resistencia (valores exactos) y base dextrógira", () => {
  const sA = [[24, 48, 0], [48, -4, 0], [0, 0, 20]].map((f) => f.map((x) => x * 1e6));
  const p = T.principales(sA);
  cerca(p.valores, [60e6, 20e6, -40e6], { rtol: 1e-12, atol: 1e-6 });
  cerca(p.vectores.map((f) => f[0]), [0.8, 0.6, 0], { atol: 1e-12 });
  assert.ok(Math.abs(T.det3(p.vectores) - 1) < 1e-12);
  const m = T.circulosMohr(p.valores);
  cerca(m.r13, 50e6, { atol: 1e-6 });
  assert.throws(() => T.circulosMohr([1, 2, 3]), /ordenados/);
});

test("presentación: semicírculos, coma decimal y signo menos", () => {
  const pts = P.semicirculo(45, 10, 4);
  assert.equal(pts.length, 5);
  cerca(pts[0].sn, 55);
  cerca(pts[4].sn, 35, { atol: 1e-12 });
  cerca(pts[2].tau, 10);
  for (const q of pts) cerca(Math.hypot(q.sn - 45, q.tau), 10, { rtol: 1e-12 });
  assert.equal(P.fmt(-11.538, 1), "−11,5");
  assert.equal(P.fmt(-0.01, 1), "0,0");
  assert.equal(P.fmt(Number.NaN), "—");
});
