// Cálculos de los interactivos de F02 (brazo inclinado de E02 y centro de
// gravedad del conjunto giratorio de E00). Mismas fórmulas que
// code/julia/referencia/generar_f02.jl; assets/js/f02-energia.test.js las
// contrasta con data/referencia/f02.json (ADR-002).
//
// Unidades SI (N, m, Pa, rad). Signos de ADR-010 y ejes de ADR-012: el brazo
// forma un ángulo β con +X₂D (X₂D = −z, Y₂D = y); el giro de seguimiento θ es
// antihorario en el dibujo (positivo alrededor de +x). Sin dependencias
// externas (ADR-013). Código original de FIM (MIT).

const RAD = Math.PI / 180;

/**
 * Voladizo inclinado un ángulo β con +X₂D, empotrado en el eje, con peso
 * propio q (N/m) y pesos puntuales P[k] a la distancia a[k] del empotramiento.
 * Para la flexión solo cuenta la componente de la gravedad normal a la barra
 * (−cos β según ȳ); para el axil, la componente axial (−sen β según x̄).
 * Devuelve la flecha δ y el giro φ en el extremo (positivos hacia −ȳ y
 * horario), y M, V y N en el empotramiento (ADR-010).
 */
export function brazo(beta, { L, EI, q, P, a }) {
  if (!(L > 0 && EI > 0)) throw new RangeError("L y EI deben ser positivos");
  if (P.length !== a.length) throw new RangeError("P y a deben tener la misma longitud");
  if (a.some((x) => x < 0 || x > L)) throw new RangeError("cada carga debe estar en 0 ≤ a ≤ L");
  const c = Math.cos(beta), s = Math.sin(beta);
  let sd = q * L ** 4 / (8 * EI), sf = q * L ** 3 / (6 * EI), sm = q * L ** 2 / 2, sp = q * L;
  P.forEach((Pk, k) => {
    const ak = a[k];
    sd += Pk * ak ** 2 * (3 * L - ak) / (6 * EI);
    sf += Pk * ak ** 2 / (2 * EI);
    sm += Pk * ak;
    sp += Pk;
  });
  return { delta: c * sd, phi: c * sf, M: -c * sm, V: -c * sp, N: -s * sp };
}

/** Ángulo β (rad) del brazo derecho y del izquierdo para un giro θ (grados). */
export function angulosBrazos(alphaDeg, thetaDeg) {
  return { der: (alphaDeg + thetaDeg) * RAD, izq: (180 - alphaDeg + thetaDeg) * RAD };
}

/** Datos del brazo sintético tal como los guarda f02.json (bloque brazo_sin). */
export function datosBrazo(ref, { conPesoPropio = true } = {}) {
  return { L: ref.L, EI: ref.EI, q: conPesoPropio ? ref.q : 0, P: ref.P, a: ref.a };
}

/**
 * Centro de gravedad en el eje óptico η de una lista de componentes
 * {m, eta}: η_G = Σ mᵢηᵢ / Σ mᵢ. Por simetría, ξ_G = 0.
 */
export function centroGravedad(componentes) {
  if (componentes.length === 0) throw new RangeError("sin componentes");
  if (componentes.some((c) => !(c.m >= 0))) throw new RangeError("las masas no pueden ser negativas");
  const m = componentes.reduce((s, c) => s + c.m, 0);
  if (!(m > 0)) throw new RangeError("la masa total debe ser positiva");
  return { m, eta: componentes.reduce((s, c) => s + c.m * c.eta, 0) / m };
}

/**
 * Par gravitatorio respecto del eje de seguimiento (+x) dividido por g, en
 * masa × longitud (especificación §3.2, decisión del 2026-11-28): con
 * r_G(θ) = R(θ)·((ξ_G, η_G) − (0, e_g)), M_g = −m g X_G(θ), es decir,
 * M_g/g = m·[(η_G − e_g)·sen θ − ξ_G·cos θ]. Positivo, antihorario (ADR-012).
 * Con G sobre el eje óptico (ξ_G = 0) es nulo en θ = 0 y cambia de signo con θ.
 */
export function parPorG(m, xiG, etaG, eg, theta) {
  const XG = Math.cos(theta) * xiG - Math.sin(theta) * (etaG - eg);
  return -m * XG;
}

/** Número con coma decimal y `dec` decimales (sin separador de miles). */
export function fmt(x, dec = 2) {
  if (!Number.isFinite(x)) return "—";
  const v = Math.abs(x) < 0.5 * 10 ** -dec ? 0 : x;
  return v.toFixed(dec).replace("-", "−").replace(".", ",");
}
