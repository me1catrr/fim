// Pruebas de rigidez-f04.js (F04 · interactivo P04).
// Contraste con data/referencia/f04.json, generado en Julia por
// code/julia/referencia/generar_f04.jl (ADR-002), y con casos cerrados a mano.
//
// Tolerancias (|a − b| ≤ atol + rtol·|b|):
// - Matrices elementales y ensamblaje: rtol = 1e-14 (mismas operaciones).
// - Desplazamientos y axiles: rtol = 1e-12 con κ ≤ 10 (condición escalada de
//   las configuraciones estables, guardada en el JSON): el error de la
//   resolución es ≲ κ·eps ≈ 2e-15; ×500 de margen por el distinto orden de
//   las operaciones entre Cholesky de Julia (LAPACK) y el de este módulo.
// - Modos de mecanismo: atol = 1e-9 (vectores normalizados a 1; Jacobi
//   converge a ~1e-15, pero un modo es un subespacio y se compara tras la
//   misma normalización que FIM.jl).
// Código original de FIM (MIT).
import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import * as R from "./rigidez-f04.js";

const leer = (rel) => readFileSync(fileURLToPath(new URL(rel, import.meta.url)), "utf8");
const ref = JSON.parse(leer("../../data/referencia/f04.json"));
const cel = ref.celosia;
const modelo = R.modeloDesdeReferencia(cel);

function cerca(a, b, { rtol = 1e-12, atol = 0 } = {}, msg = "") {
  if (Array.isArray(a)) {
    assert.equal(a.length, b.length, `${msg}: longitud`);
    a.forEach((x, i) => cerca(x, b[i], { rtol, atol }, `${msg}[${i}]`));
    return;
  }
  const lim = atol + rtol * Math.abs(b);
  assert.ok(Math.abs(a - b) <= lim, `${msg}: ${a} frente a ${b} (tolerancia ${lim})`);
}

test("rigidez de la barra 3 (triángulo 3-4-5) igual a la de Julia y a la forma cerrada", () => {
  const nodos = cel.conect[2];
  const ex = nodos.map((k) => cel.coord[k - 1][0]);
  const ey = nodos.map((k) => cel.coord[k - 1][1]);
  const Ke = R.rigidezBarra2d(ex, ey, cel.E, cel.A[2]).map((f) => f.map((x) => x / 1e8));
  cerca(Ke, cel.e3.Ke_1e8, { rtol: 1e-14, atol: 1e-14 }, "Ke3");
  // A mano: EA/L = 1e8 N/m, c = 0,8, s = −0,6.
  cerca(Ke[0], [0.64, -0.48, -0.64, 0.48], { atol: 1e-14 }, "fila 1");
  // Simetría y rango 1 (filas proporcionales); suma de filas nula (equilibrio).
  for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) assert.equal(Ke[i][j], Ke[j][i]);
  Ke.forEach((f, i) => cerca(f.reduce((a, x, k) => a + (k % 2 === 0 ? x : 0), 0), 0, { atol: 1e-14 }, `ΣX fila ${i}`));
});

test("matriz global ensamblada igual a la de Julia; quién contribuye a cada término", () => {
  const { K, quien } = R.ensamblarCelosia(modelo, [1, 2, 3]);
  cerca(K.map((f) => f.map((x) => x / 1e6)), cel.K_MN, { rtol: 1e-14, atol: 1e-9 }, "K");
  assert.deepEqual(quien[4][4], [1, 3], "K55: barras 1 y 3");
  assert.deepEqual(quien[5][5], [2, 3], "K66: barras 2 y 3");
  assert.deepEqual(quien[0][4], [1], "K15: solo la barra 1");
});

test("configuraciones de P04: estabilidad, rango, desplazamientos, axiles y modos como en Julia", () => {
  for (const c of ref.p04.configuraciones) {
    const res = R.analizarCelosia(modelo, { barras: c.barras, prescritos: c.prescritos });
    assert.equal(res.mecanismo, c.mecanismo, `${c.id}: mecanismo`);
    assert.deepEqual(res.libres, c.libres, `${c.id}: libres`);
    assert.equal(res.rango, c.rango, `${c.id}: rango`);
    assert.deepEqual(res.sinRigidez, c.sin_rigidez, `${c.id}: sin rigidez`);
    if (c.mecanismo) {
      cerca(res.modo, c.modo, { atol: 1e-9 }, `${c.id}: modo`);
      assert.match(R.explicar(res), c.sin_rigidez.length ? /K_ii = 0/ : /Modo sin deformación/);
    } else {
      assert.ok(c.condicion < 10, `${c.id}: κ pequeño justifica la tolerancia`);
      cerca(res.u.map((x) => x * 1e3), c.u_mm, { rtol: 1e-12, atol: 1e-15 }, `${c.id}: u`);
      cerca(res.N.map((x) => x / 1e3), c.N_kN, { rtol: 1e-12, atol: 1e-12 }, `${c.id}: N`);
      cerca(res.condicion, c.condicion, { rtol: 1e-10 }, `${c.id}: κ`);
    }
  }
});

test("caso base: solución manual 2×2 y equilibrio del nudo 3", () => {
  const res = R.analizarCelosia(modelo, { barras: [1, 2, 3], prescritos: cel.prescritos });
  const K55 = 0.75e8 + 0.64e8, K56 = -0.48e8, K66 = 0.5e8 + 0.36e8;
  const det = K55 * K66 - K56 * K56;
  cerca(res.u[4], (-K56 * -80e3) / det, { rtol: 1e-13 }, "u_X3 (Cramer)");
  cerca(res.u[5], (K55 * -80e3) / det, { rtol: 1e-13 }, "u_Y3 (Cramer)");
  const [N1, N2, N3] = res.N;
  cerca(-N1 - 0.8 * N3, 0, { atol: 1e-9 }, "ΣX nudo 3");
  cerca(N2 + 0.6 * N3 - 80e3, 0, { atol: 1e-9 }, "ΣY nudo 3");
  assert.ok(N1 < 0 && N2 > 0 && N3 > 0, "barra 1 comprimida; 2 y 3 traccionadas");
});

test("mecanismo con una sola barra: el nudo 3 se mueve perpendicular a la barra 3", () => {
  const res = R.analizarCelosia(modelo, { barras: [3], prescritos: cel.prescritos });
  assert.ok(res.mecanismo);
  // Dirección de la barra (0,8, −0,6): el modo (u5, u6) debe ser ortogonal a ella.
  cerca(0.8 * res.modo[4] - 0.6 * res.modo[5], 0, { atol: 1e-12 }, "ortogonal a x̄");
});

test("el mensaje de mecanismo de la costilla (k_φ = 0) que cita el capítulo es el de Julia", () => {
  const capitulo = leer("../../chapters/f04-rigidez/index.qmd");
  const m = ref.e04.mecanismo;
  assert.equal(m.tipo, "giro");
  assert.equal(m.nudo_centro, 1);
  // El capítulo reproduce la frase clave del diagnóstico (no se teclea de memoria).
  const clave = m.mensaje.match(/giro rígido de los nudos [^.]*\(0\.0, 0\.0\)/)[0];
  assert.ok(capitulo.includes(clave), `el capítulo debe citar: «${clave}»`);
});
