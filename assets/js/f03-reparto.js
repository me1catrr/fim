// F03 · Interactivo «¿Quién se queda la carga?»: reparto de P entre el brazo
// y el tirante de E03 (benchmark B-13) por el método de flexibilidad.
//
// Mismas fórmulas que `tirante_flexibilidad` de
// code/julia/referencia/generar_f03.jl; contraste en f03-reparto.test.js con
// data/referencia/f03.json y b13.json (ADR-002). SI coherente (N, m, Pa).
// Sistema computacional 2D (ADR-012): A = (0, 0) empotramiento, B = (L, 0),
// C = (0, h) anclaje del tirante; P hacia abajo en B. Signos de ADR-010.
// Sin dependencias. Código original de FIM (MIT).

function positivo(nombre, v) {
  if (!Number.isFinite(v) || v <= 0) throw new RangeError(`${nombre} debe ser un número positivo (es ${v})`);
  return v;
}

/**
 * Solución de E03 por flexibilidad (incógnita: esfuerzo del tirante X,
 * tracción positiva). Con At = 0 reproduce el voladizo sin tirante de B-08 (X = 0).
 */
export function reparto({ L, h, E, A, I, Et, At, P }) {
  positivo("L", L); positivo("h", h); positivo("E", E); positivo("A", A);
  positivo("I", I); positivo("Et", Et); positivo("P", P);
  if (!Number.isFinite(At) || At < 0) throw new RangeError(`At no puede ser negativa (es ${At})`);
  const Lt = Math.hypot(L, h);
  const s = h / Lt, c = L / Lt;                  // sen α y cos α
  const fb = (s * s * L ** 3) / (3 * E * I);     // flexión del brazo
  const fa = (c * c * L) / (E * A);              // axil del brazo
  const ft = At > 0 ? Lt / (Et * At) : Infinity; // alargamiento del tirante
  const f11 = fb + fa + ft;
  const d1P = (-P * s * L ** 3) / (3 * E * I);
  const X = Number.isFinite(ft) ? -d1P / f11 : 0; // f11·X + d1P = 0
  const F = P - X * s;                            // carga que se queda el brazo
  const delta0 = (P * L ** 3) / (3 * E * I);      // voladizo sin tirante (B-08)
  return {
    Lt, s, c, fb, fa, ft, f11, d1P, X, F,
    fraccion: (X * s) / P,
    delta: (F * L ** 3) / (3 * E * I),
    delta0,
    deltaRel: F / P,
    Nbrazo: -X * c,        // compresión (N < 0)
    Vbrazo: -F,            // V < 0 (ADR-010)
    MA: -F * L,            // flector en A: tracciona la fibra superior
    alfaDeg: (Math.atan2(h, L) * 180) / Math.PI,
  };
}

/** Formato con coma decimal y cifras fijas. */
export function fmt(x, dec = 1) {
  // Signo menos tipográfico (U+2212), como el shortcode `num` del libro.
  return x.toLocaleString("es-ES", { minimumFractionDigits: dec, maximumFractionDigits: dec }).replace("-", "\u2212");
}
