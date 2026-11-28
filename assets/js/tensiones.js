// Tensiones, deformaciones y constitutivas en un punto (F01 · P01).
// Funciones puras, sin DOM ni dependencias: las usa el interactivo P01 (OJS) y
// se contrastan con data/referencia/f01.json, generado en Julia
// (code/julia/referencia/generar_f01.jl), en assets/js/tensiones.test.js.
//
// Convenios (los mismos que la propuesta Julia TensionesF01 y FIM.jl; ADR-010):
//  - SI: Pa, m, deformaciones adimensionales. La presentación (MPa, με) la
//    hace quien llama.
//  - Tracción positiva. sigma[i][j]: i = normal del plano, j = dirección.
//  - γ ingenieril = 2 εij. Estados planos: ε = [εx, εy, γxy], σ = [σx, σy, τxy].
//  - Principales ordenados l1 >= l2 >= l3; v1 y v2 con su primera componente no
//    nula positiva y v3 = v1 × v2 (base dextrógira).
//  - (x, y, z): ejes del punto material declarados en cada problema (ADR-012).
// Las matrices son arrays de filas [[a,b,c],[d,e,f],[g,h,i]].
//
// Adaptado de resistencia@3b2d487, recursos/js/tensiones.js (MIT, © 2026
// Rafael Castro Triguero): álgebra 3×3, Jacobi y Mohr. Cambios: SI, nombres
// alineados con TensionesF01, funciones nuevas de deformaciones y
// constitutivas, supresión de lo que F01 no usa. Código original de FIM (MIT)
// en el resto.

const EPS = 1e-12;

// ---------- álgebra 3×3 mínima ----------
export const identidad = () => [[1, 0, 0], [0, 1, 0], [0, 0, 1]];
export const transpuesta = (A) => A[0].map((_, j) => A.map((fila) => fila[j]));
export const producto = (A, B) =>
  A.map((fila) => B[0].map((_, j) => fila.reduce((s, a, k) => s + a * B[k][j], 0)));
export const matVec = (A, v) => A.map((fila) => fila.reduce((s, a, k) => s + a * v[k], 0));
export const punto = (a, b) => a.reduce((s, x, i) => s + x * b[i], 0);
export const norma = (a) => Math.sqrt(punto(a, a));
export const cruz = (a, b) => [
  a[1] * b[2] - a[2] * b[1],
  a[2] * b[0] - a[0] * b[2],
  a[0] * b[1] - a[1] * b[0],
];
export const traza = (A) => A[0][0] + A[1][1] + A[2][2];
export const det3 = (A) =>
  A[0][0] * (A[1][1] * A[2][2] - A[1][2] * A[2][1]) -
  A[0][1] * (A[1][0] * A[2][2] - A[1][2] * A[2][0]) +
  A[0][2] * (A[1][0] * A[2][1] - A[1][1] * A[2][0]);
const maxAbs = (A) => Math.max(...A.flat().map(Math.abs));
const restar = (A, B) => A.map((f, i) => f.map((x, j) => x - B[i][j]));

export function esSimetrica(A, rtol = 1e-12) {
  if (!Array.isArray(A) || A.length !== 3 || A.some((f) => !Array.isArray(f) || f.length !== 3)) return false;
  const escala = maxAbs(A);
  if (escala === 0) return true;
  return maxAbs(restar(A, transpuesta(A))) <= rtol * escala;
}

// ---------- constantes elásticas ----------
/** Lanza un error razonado si (E, nu) no describen un material isótropo estable. */
export function comprobarElasticas(E, nu) {
  if (!Number.isFinite(E) || !Number.isFinite(nu)) throw new Error("E y ν deben ser números finitos");
  if (E < 1 && nu > 1) throw new Error(`E = ${E} Pa y ν = ${nu}: ¿has intercambiado E y ν?`);
  if (!(E > 0)) throw new Error(`E = ${E} Pa: el módulo de elasticidad debe ser positivo`);
  if (!(nu > -1 && nu < 0.5)) throw new Error(`ν = ${nu} fuera de (−1, 1/2)`);
}

/** {lambda, mu} de Lamé (Pa). */
export function constantesLame(E, nu) {
  comprobarElasticas(E, nu);
  return { lambda: (E * nu) / ((1 + nu) * (1 - 2 * nu)), mu: E / (2 * (1 + nu)) };
}

export const moduloCortante = (E, nu) => constantesLame(E, nu).mu;

export function moduloVolumetrico(E, nu) {
  comprobarElasticas(E, nu);
  return E / (3 * (1 - 2 * nu));
}

// ---------- constitutivas ----------
/**
 * Matriz constitutiva 3×3 de un estado plano, σ = D ε con ε = [εx, εy, γxy]:
 * tipo "tension_plana" (σz = 0) o "deformacion_plana" (εz = 0).
 */
export function matrizConstitutiva(tipo, E, nu) {
  comprobarElasticas(E, nu);
  if (tipo === "tension_plana") {
    const c = E / (1 - nu * nu);
    return [[c, c * nu, 0], [c * nu, c, 0], [0, 0, (c * (1 - nu)) / 2]];
  }
  if (tipo === "deformacion_plana") {
    const c = E / ((1 + nu) * (1 - 2 * nu));
    return [[c * (1 - nu), c * nu, 0], [c * nu, c * (1 - nu), 0], [0, 0, (c * (1 - 2 * nu)) / 2]];
  }
  throw new Error(`tipo «${tipo}» no reconocido: usa "tension_plana" o "deformacion_plana"`);
}

export const deformacionZTensionPlana = (ex, ey, nu) => (-nu * (ex + ey)) / (1 - nu);
export const tensionZDeformacionPlana = (sx, sy, nu) => nu * (sx + sy);

/**
 * Completa en 3D un estado plano [εx, εy, γxy]: {sigma (Pa), eps} como tensores 3×3.
 */
export function tensorEstadoPlano(tipo, epsPlano, E, nu) {
  if (!Array.isArray(epsPlano) || epsPlano.length !== 3 || !epsPlano.every(Number.isFinite)) {
    throw new Error("epsPlano debe ser [εx, εy, γxy] con números finitos");
  }
  const [ex, ey, g] = epsPlano;
  const [sx, sy, t] = matVec(matrizConstitutiva(tipo, E, nu), epsPlano);
  const ez = tipo === "tension_plana" ? deformacionZTensionPlana(ex, ey, nu) : 0;
  const sz = tipo === "tension_plana" ? 0 : tensionZDeformacionPlana(sx, sy, nu);
  return {
    sigma: [[sx, t, 0], [t, sy, 0], [0, 0, sz]],
    eps: [[ex, g / 2, 0], [g / 2, ey, 0], [0, 0, ez]],
  };
}

/** Densidad de energía de deformación W = ½ σ:ε (J/m³ = Pa). */
export function densidadEnergia(sigma, eps) {
  let s = 0;
  for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) s += sigma[i][j] * eps[i][j];
  return s / 2;
}

/** Roseta rectangular 0°/45°/90°: {epsX, epsY, gammaXY}. */
export function deformacionesRosetaRectangular(ea, eb, ec) {
  return { epsX: ea, epsY: ec, gammaXY: 2 * eb - ea - ec };
}

// ---------- valores principales (Jacobi cíclico) ----------
/** {valores (desc.), vectores (columnas), Q = vectores^T} de un tensor simétrico 3×3. */
export function principales(A0) {
  if (!esSimetrica(A0)) throw new Error("el tensor debe ser simétrico");
  const A = A0.map((f) => f.slice());
  let V = identidad();
  const escala = Math.max(maxAbs(A), Number.MIN_VALUE);
  for (let barrido = 0; barrido < 60; barrido++) {
    const fuera = Math.abs(A[0][1]) + Math.abs(A[0][2]) + Math.abs(A[1][2]);
    if (fuera <= 1e-15 * escala) break;
    for (const [p, q] of [[0, 1], [0, 2], [1, 2]]) {
      if (Math.abs(A[p][q]) <= 1e-300) continue;
      const theta = (A[q][q] - A[p][p]) / (2 * A[p][q]);
      const t = Math.sign(theta || 1) / (Math.abs(theta) + Math.sqrt(theta * theta + 1));
      const c = 1 / Math.sqrt(t * t + 1);
      const s = t * c;
      for (let k = 0; k < 3; k++) {
        const akp = A[k][p];
        const akq = A[k][q];
        A[k][p] = c * akp - s * akq;
        A[k][q] = s * akp + c * akq;
      }
      for (let k = 0; k < 3; k++) {
        const apk = A[p][k];
        const aqk = A[q][k];
        A[p][k] = c * apk - s * aqk;
        A[q][k] = s * apk + c * aqk;
      }
      for (let k = 0; k < 3; k++) {
        const vkp = V[k][p];
        const vkq = V[k][q];
        V[k][p] = c * vkp - s * vkq;
        V[k][q] = s * vkp + c * vkq;
      }
    }
  }
  const orden = [0, 1, 2].sort((a, b) => A[b][b] - A[a][a]);
  const valores = orden.map((i) => A[i][i]);
  const col = (j) => [V[0][orden[j]], V[1][orden[j]], V[2][orden[j]]];
  const signo = (v) => {
    const i = v.findIndex((x) => Math.abs(x) > EPS);
    return i >= 0 && v[i] < 0 ? v.map((x) => -x) : v;
  };
  const v1 = signo(col(0));
  const v2 = signo(col(1));
  const v3 = cruz(v1, v2);
  const vectores = [0, 1, 2].map((i) => [v1[i], v2[i], v3[i]]);
  return { valores, vectores, Q: transpuesta(vectores) };
}

// ---------- Mohr (verificación) ----------
export function circulosMohr(l) {
  const [s1, s2, s3] = l;
  if (!(s1 >= s2 && s2 >= s3)) throw new Error("los valores principales deben venir ordenados l1 >= l2 >= l3");
  return {
    c13: (s1 + s3) / 2, r13: (s1 - s3) / 2,
    c12: (s1 + s2) / 2, r12: (s1 - s2) / 2,
    c23: (s2 + s3) / 2, r23: (s2 - s3) / 2,
  };
}

export const tauMax = (l) => (l[0] - l[2]) / 2;

/** Centro y radio del círculo de Mohr del plano x–y (el que se dibuja en 2D). */
export function circuloPlano(sigma) {
  const c = (sigma[0][0] + sigma[1][1]) / 2;
  const r = Math.hypot((sigma[0][0] - sigma[1][1]) / 2, sigma[0][1]);
  return { c, r };
}

/** Ángulo θp (rad) de la dirección principal mayor del plano x–y, medido desde x. */
export const anguloPrincipalPlano = (sigma) => Math.atan2(2 * sigma[0][1], sigma[0][0] - sigma[1][1]) / 2;
