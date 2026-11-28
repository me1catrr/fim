// P01 · Datos para el interactivo «tensor, principales y círculos de Mohr» de F01.
// Funciones puras (sin DOM): convierten la entrada del alumnado (με) en el
// estado 3D de un punto con tensiones.js y preparan los puntos que dibuja
// Observable Plot. La física está en tensiones.js; aquí solo hay unidades de
// presentación (MPa, με) y geometría del dibujo. Código original de FIM (MIT).
//
// Contraste: assets/js/tensiones.test.js comprueba estas salidas contra
// data/referencia/f01.json (generado en Julia).

import {
  tensorEstadoPlano, principales, circulosMohr, tauMax, circuloPlano,
  anguloPrincipalPlano, densidadEnergia,
} from "./tensiones.js";

export const MPA = 1e6;
export const MICRO = 1e-6;

/**
 * Estado completo del punto a partir de deformaciones en με.
 * @param {{ex: number, ey: number, gxy: number}} epsMicro εx, εy, γxy en με
 * @param {"tension_plana"|"deformacion_plana"} tipo
 * @param {number} E módulo (Pa)
 * @param {number} nu coeficiente de Poisson
 */
export function estadoPunto(epsMicro, tipo, E, nu) {
  const { ex, ey, gxy } = epsMicro;
  const est = tensorEstadoPlano(tipo, [ex * MICRO, ey * MICRO, gxy * MICRO], E, nu);
  const p = principales(est.sigma);
  const l = p.valores.map((v) => v / MPA);
  const mohr = circulosMohr(l);
  const plano = circuloPlano(est.sigma);
  const tauPlano = plano.r / MPA;
  const tmax = tauMax(l);
  return {
    sigmaMPa: { x: est.sigma[0][0] / MPA, y: est.sigma[1][1] / MPA, z: est.sigma[2][2] / MPA, xy: est.sigma[0][1] / MPA },
    epsZMicro: est.eps[2][2] / MICRO,
    principalesMPa: l,
    mohr,
    tauMaxMPa: tmax,
    // Tensión equivalente de Tresca, σ1 − σ3 (criterio del Bloque II): solo para
    // avisar de que el estado sale del rango elástico al compararla con fy.
    trescaMPa: l[0] - l[2],
    tauPlanoMPa: tauPlano,
    // ¿La tangencial máxima sale del círculo del plano x–y o de uno que contiene z?
    tauMaxFueraDelPlano: tmax > tauPlano * (1 + 1e-9) + 1e-12,
    thetaPDeg: (anguloPrincipalPlano(est.sigma) * 180) / Math.PI,
    W: densidadEnergia(est.sigma, est.eps),
  };
}

/**
 * ¿El estado sale del rango elástico? Compara la tensión de Tresca (σ1 − σ3,
 * MPa) con el límite elástico fy (MPa). Es el criterio del aviso de P01.
 */
export function fueraDeRangoElastico(estado, fyMPa) {
  if (!(fyMPa > 0)) throw new Error("fy debe ser positivo (MPa)");
  return estado.trescaMPa > fyMPa;
}

/** Puntos de un semicírculo superior de Mohr (centro c, radio r), en MPa. */
export function semicirculo(c, r, n = 90) {
  const pts = [];
  for (let k = 0; k <= n; k++) {
    const a = (Math.PI * k) / n;
    pts.push({ sn: c + r * Math.cos(a), tau: r * Math.sin(a) });
  }
  return pts;
}

/** Los tres semicírculos (13, 12, 23) listos para Plot.line. */
export function trazasMohr(mohr, n = 90) {
  return {
    c13: semicirculo(mohr.c13, mohr.r13, n),
    c12: semicirculo(mohr.c12, mohr.r12, n),
    c23: semicirculo(mohr.c23, mohr.r23, n),
  };
}

/** Número con coma decimal y signo menos tipográfico (presentación en español). */
export function fmt(x, dec = 1) {
  if (!Number.isFinite(x)) return "—";
  let s = x.toFixed(dec);
  if (Number(s) === 0) s = s.replace(/^-/, "");
  return s.replace("-", "−").replace(".", ",");
}
