// Roseta rectangular de E01 (F01): lecturas al girar la roseta. Funciones puras,
// sin DOM ni dependencias externas; las usa assets/js/roseta.js y se contrastan
// con data/referencia/f01.json (Julia) en assets/js/roseta-core.test.js.
// Código original de FIM (MIT).
//
// Convenios (F01, problema resuelto 2; ADR-010 y ADR-012):
//  - Ejes de la galga: x̄ a lo largo del brazo, ȳ = x̄ girado +90° alrededor del
//    eje de seguimiento +x (hacia el lector); (x̄, ȳ, x) es dextrógiro.
//  - Ángulos en grados, medidos desde x̄ hacia +ȳ (antihorario en el dibujo).
//  - La roseta girada ψ tiene sus galgas a ψ, ψ + 45° y ψ + 90° (a, b, c).
//  - Deformaciones en microdeformaciones (με), γ ingenieril.
//  - Dibujo: SVG con y hacia abajo; un ángulo θ se dibuja hacia (cos θ, −sen θ).

import { deformacionesRosetaRectangular } from "./tensiones.js";
import { fmt } from "./tensiones-p01.js";

export const GRAD = Math.PI / 180;
export const ANGULOS_GALGAS = Object.freeze([0, 45, 90]);
export const NOMBRES_GALGAS = Object.freeze(["a", "b", "c"]);
export const PSI_MIN = -90;
export const PSI_MAX = 90;

/** ε(θ) = εx̄ cos²θ + εȳ sen²θ + γ sen θ cos θ. */
export function deformacionEnDireccion({ epsX, epsY, gammaXY }, thetaDeg) {
  const t = thetaDeg * GRAD;
  const c = Math.cos(t);
  const s = Math.sin(t);
  return epsX * c * c + epsY * s * s + gammaXY * s * c;
}

/** Lecturas [εa, εb, εc] de la roseta girada ψ grados. */
export function lecturas(estado, psiDeg) {
  return ANGULOS_GALGAS.map((a) => deformacionEnDireccion(estado, psiDeg + a));
}

/** Estado en los ejes girados ψ, obtenido de las tres lecturas (como en E01). */
export function estadoGirado(estado, psiDeg) {
  const [a, b, c] = lecturas(estado, psiDeg);
  return deformacionesRosetaRectangular(a, b, c);
}

/** Deformaciones principales del plano y dirección θp de ε1 (grados, en (−90°, 90°]). */
export function principalesPlano({ epsX, epsY, gammaXY }) {
  const centro = (epsX + epsY) / 2;
  const radio = Math.hypot((epsX - epsY) / 2, gammaXY / 2);
  const thetaP = (0.5 * Math.atan2(gammaXY, epsX - epsY)) / GRAD;
  return { e1: centro + radio, e2: centro - radio, centro, radio, thetaP };
}

/**
 * Estado de deformación a partir de los valores que inyecta figura.lua
 * (data-fim-valores, claves «ruta.clave» del JSON de referencia). Se calcula
 * desde las lecturas de las galgas, como en el problema resuelto 2.
 */
export function estadoDesdeValores(valores, prefijo = "e01") {
  const leer = (clave) => {
    const v = valores?.[`${prefijo}.${clave}`];
    if (typeof v !== "number" || !Number.isFinite(v)) throw new Error(`falta ${prefijo}.${clave} en los datos de referencia`);
    return v;
  };
  return deformacionesRosetaRectangular(leer("eps_a_me"), leer("eps_b_me"), leer("eps_c_me"));
}

/** Ángulo de giro admitido: entero entre PSI_MIN y PSI_MAX. */
export function limitarGiro(psi) {
  const n = Math.round(Number(psi));
  if (!Number.isFinite(n)) return 0;
  return Math.min(PSI_MAX, Math.max(PSI_MIN, n));
}

/** Ángulo equivalente en [−90°, 90°): ε(θ) tiene periodo 180°. */
export function anguloEnSemiperiodo(thetaDeg) {
  return ((((thetaDeg + 90) % 180) + 180) % 180) - 90;
}

// ---------- geometría del dibujo (y hacia abajo) ----------

/** Punto a distancia r del centro en la dirección θ (medida de x̄ hacia +ȳ). */
export function puntoEnDireccion(cx, cy, r, thetaDeg) {
  const t = thetaDeg * GRAD;
  return [cx + r * Math.cos(t), cy - r * Math.sin(t)];
}

const n2 = (x) => (Math.abs(x) < 5e-3 ? 0 : Math.round(x * 100) / 100);

/** Arco de radio r desde θ1 hasta θ2 (antihorario si θ2 > θ1). Vacío si coinciden. */
export function arco(cx, cy, r, desde, hasta) {
  if (Math.abs(hasta - desde) < 1e-9) return "";
  const [x1, y1] = puntoEnDireccion(cx, cy, r, desde);
  const [x2, y2] = puntoEnDireccion(cx, cy, r, hasta);
  const grande = Math.abs(hasta - desde) > 180 ? 1 : 0;
  const barrido = hasta > desde ? 0 : 1; // en SVG, 0 = antihorario en pantalla
  return `M${n2(x1)},${n2(y1)} A${r},${r} 0 ${grande} ${barrido} ${n2(x2)},${n2(y2)}`;
}

/** Transformación SVG que gira ψ (antihorario en pantalla) alrededor de (cx, cy). */
export function transformacionGiro(psiDeg, cx, cy) {
  return `rotate(${n2(-psiDeg)} ${cx} ${cy})`;
}

/** Curva ε(θ) para θ en [−90°, 90°] en un rectángulo de dibujo. */
export function curvaDeformacion(estado, { x0, x1, y0, y1, emin, emax, paso = 2 }) {
  const ex = (t) => x0 + ((t + 90) / 180) * (x1 - x0);
  const ey = (e) => y1 - ((e - emin) / (emax - emin)) * (y1 - y0);
  const puntos = [];
  for (let t = -90; t <= 90 + 1e-9; t += paso) puntos.push(`${n2(ex(t))},${n2(ey(deformacionEnDireccion(estado, t)))}`);
  return { d: `M${puntos.join(" L")}`, x: ex, y: ey };
}

/** Escala vertical de la curva: múltiplos de 100 με que contienen ε1, ε2 y 0. */
export function escalaCurva(estado) {
  const { e1, e2 } = principalesPlano(estado);
  const emin = Math.floor(Math.min(e2, 0) / 100) * 100;
  const emax = Math.ceil(Math.max(e1, 0) / 100) * 100;
  return emax > emin ? { emin, emax } : { emin: emin - 100, emax: emax + 100 };
}

// ---------- textos ----------

export const textoMicro = (x) => `${fmt(x, 0)} με`;
export const textoGrados = (x, dec = 0) => `${fmt(x, dec)}°`;

/** Resumen para la región viva y la tabla. */
export function textoLecturas(psi, [a, b, c]) {
  return `ψ = ${textoGrados(psi)}: εa = ${textoMicro(a)}, εb = ${textoMicro(b)}, εc = ${textoMicro(c)}; ` +
    `εa + εc = ${textoMicro(a + c)}.`;
}
