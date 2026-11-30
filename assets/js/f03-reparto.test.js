// Pruebas de f03-reparto.js (F03 · interactivo del reparto brazo–tirante).
// Contraste con data/referencia/f03.json, generado en Julia por
// code/julia/referencia/generar_f03.jl, y con data/referencia/b13.json
// (B-13 resuelto con el motor de rigidez de FIM.jl). ADR-002.
//
// Tolerancias (|a − b| ≤ atol + rtol·|b|):
// - frente a la flexibilidad de Julia: rtol = 1e-12 (mismas operaciones,
//   salvo el orden);
// - frente al motor de rigidez (b13.json y columnas *_matricial del barrido):
//   rtol = barrido_contraste.tol de f03.json (10⁻⁸), cota holgada: la de una
//   resolución estable, 10·κ·eps·(P/F), con κ = reproducibilidad.condicion_max
//   y P/F = reproducibilidad.amplificacion_P_F, está unas
//   barrido_contraste.margen veces por debajo (cifras en el JSON).
// Código original de FIM (MIT).
import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { reparto, fmt } from "./f03-reparto.js";

const leer = (n) =>
  JSON.parse(readFileSync(fileURLToPath(new URL(`../../data/referencia/${n}`, import.meta.url)), "utf8"));
const f03 = leer("f03.json");
const b13 = leer("b13.json");
const datos = f03.e03.datos;
const TOL = f03.barrido_contraste.tol;

function cerca(a, b, rtol = 1e-12, atol = 0, msg = "") {
  const lim = atol + rtol * Math.abs(b);
  assert.ok(Math.abs(a - b) <= lim, `${msg}: ${a} frente a ${b} (tolerancia ${lim})`);
}

test("E03 (B-13): flexibilidad igual a la de Julia y al motor de rigidez", () => {
  const r = reparto(datos);
  cerca(r.f11, f03.e03.f11, 1e-12, 0, "f11");
  cerca(r.X, f03.e03.X, 1e-12, 0, "X");
  cerca(r.delta, f03.e03.delta, 1e-12, 0, "δ");
  cerca(r.X, b13.matricial.X, TOL, 0, "X frente al motor");
  cerca(r.delta, b13.matricial.delta, TOL, 0, "δ frente al motor");
  cerca(r.MA, b13.matricial.M_A, TOL, 0, "M_A frente al motor");
  cerca(r.Nbrazo, b13.matricial.N_brazo, TOL, 0, "N del brazo frente al motor");
});

test("barrido del área del tirante: Julia (flexibilidad y rigidez)", () => {
  for (const fila of f03.barrido_At) {
    const r = reparto({ ...datos, At: fila.At });
    cerca(r.fraccion, fila.fraccion, 1e-12, 1e-15, `fracción (factor ${fila.factor})`);
    cerca(r.delta, fila.delta, 1e-12, 0, `δ (factor ${fila.factor})`);
    cerca(r.delta, fila.delta_matricial, TOL, 1e-15, `δ motor (factor ${fila.factor})`);
  }
});

test("barrido de la altura del anclaje: Julia", () => {
  for (const fila of f03.barrido_h) {
    const r = reparto({ ...datos, h: fila.h });
    cerca(r.fraccion, fila.fraccion, 1e-12, 0, `fracción (h = ${fila.h})`);
    cerca(r.delta * 1, fila.delta_matricial, TOL, 0, `δ motor (h = ${fila.h})`);
    cerca(r.alfaDeg, fila.alfa_deg, 1e-12, 0, `α (h = ${fila.h})`);
  }
});

test("identidades y casos límite", () => {
  const r = reparto(datos);
  // La fracción que recoge el tirante es la parte de f11 debida a la flexión.
  cerca(r.fraccion, r.fb / r.f11, 1e-12, 0, "fracción = f_b/f11");
  cerca(r.deltaRel, 1 - r.fraccion, 1e-12, 0, "δ/δ0 = 1 − fracción");
  // Sin tirante: voladizo de B-08.
  const r0 = reparto({ ...datos, At: 0 });
  assert.equal(r0.X, 0);
  cerca(r0.delta, f03.e03.delta0, 1e-12, 0, "δ0");
  // Tirante muy rígido: la fracción tiende a f_b/(f_b + f_a) < 1.
  const rinf = reparto({ ...datos, At: 1e6 });
  cerca(rinf.fraccion, r.fb / (r.fb + r.fa), 1e-6, 0, "límite A_t → ∞");
  // Duplicar A_t no duplica la carga del tirante.
  cerca(reparto({ ...datos, At: 2 * datos.At }).fraccion * 100, f03.e03.doble_At_fraccion_pct, 1e-12, 0, "2·A_t");
});

test("datos no válidos: mensajes razonados", () => {
  assert.throws(() => reparto({ ...datos, h: 0 }), /h debe ser/);
  assert.throws(() => reparto({ ...datos, At: -1 }), /negativa/);
  assert.throws(() => reparto({ ...datos, E: Number.NaN }), /E debe ser/);
  assert.equal(fmt(94.1707, 1), "94,2");
  assert.equal(fmt(-9.417, 2), "\u22129,42");
});
