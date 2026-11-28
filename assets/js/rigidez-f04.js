// Núcleo del interactivo P04 de F04 (ensamblaje y mecanismos de una celosía).
//
// Reproduce en el navegador, para barras articuladas planas, los pasos de
// FIM.jl: rigidez_barra2d, ensamblar!, diagnosticar_rigidez (rango de la
// rigidez reducida escalada, K̃ = S K_LL S con S = diag(1/√K_ii)), resolver
// (Cholesky, sin inversas) y esfuerzos_barra2d. Se contrasta con
// data/referencia/f04.json, generado en Julia por
// code/julia/referencia/generar_f04.jl (ADR-002), en
// assets/js/rigidez-f04.test.js.
//
// Sistema computacional 2D de ADR-012 (X₂D = −z, Y₂D = y); gdl por nudo
// (u_X, u_Y), numerados nodo a nodo desde 1 como numerar_gdl. N > 0 a
// tracción (ADR-010). SI coherente (m, N, Pa).
//
// Código original de FIM (MIT). Sin dependencias.

const EPS = Number.EPSILON;

/** Longitud y cosenos directores del eje x̄ (de i a j). */
export function geometriaBarra(ex, ey) {
  const dx = ex[1] - ex[0];
  const dy = ey[1] - ey[0];
  const L = Math.hypot(dx, dy);
  if (!(L > 0) || !Number.isFinite(L)) throw new Error("elemento degenerado");
  return { L, c: dx / L, s: dy / L };
}

/** Rigidez 4×4 de una barra articulada en el sistema 2D: (EA/L)·[c² cs …]. */
export function rigidezBarra2d(ex, ey, E, A) {
  const { L, c, s } = geometriaBarra(ex, ey);
  const k = (E * A) / L;
  const b = [
    [c * c, c * s],
    [c * s, s * s],
  ];
  const K = [];
  for (let i = 0; i < 4; i++) {
    K.push([]);
    for (let j = 0; j < 4; j++) {
      const signo = (i < 2) === (j < 2) ? 1 : -1;
      K[i].push(signo * k * b[i % 2][j % 2]);
    }
  }
  return K;
}

/** gdl (base 1) de un elemento de nudos [i, j] con 2 gdl por nudo. */
export const gdlBarra = ([i, j]) => [2 * i - 1, 2 * i, 2 * j - 1, 2 * j];

const ceros = (n, m) => Array.from({ length: n }, () => new Array(m).fill(0));

/**
 * Ensambla la celosía. `modelo` = {coord, conect, E, A, f}; `barras` (base 1).
 * Devuelve K (n×n) y la lista de barras que contribuyen a cada término.
 */
export function ensamblarCelosia(modelo, barras) {
  const n = 2 * modelo.coord.length;
  const K = ceros(n, n);
  const quien = Array.from({ length: n }, () => Array.from({ length: n }, () => []));
  for (const e of barras) {
    const nodos = modelo.conect[e - 1];
    const ex = nodos.map((k) => modelo.coord[k - 1][0]);
    const ey = nodos.map((k) => modelo.coord[k - 1][1]);
    const Ke = rigidezBarra2d(ex, ey, modelo.E, modelo.A[e - 1]);
    const g = gdlBarra(nodos);
    for (let a = 0; a < 4; a++)
      for (let b = 0; b < 4; b++) {
        K[g[a] - 1][g[b] - 1] += Ke[a][b];
        if (Ke[a][b] !== 0) quien[g[a] - 1][g[b] - 1].push(e);
      }
  }
  return { K, quien };
}

/** Autovalores y autovectores de una matriz simétrica (Jacobi cíclico), crecientes. */
export function autoSimetrica(M) {
  const n = M.length;
  const a = M.map((f) => f.slice());
  const V = ceros(n, n);
  for (let i = 0; i < n; i++) V[i][i] = 1;
  for (let barrido = 0; barrido < 100; barrido++) {
    let fuera = 0;
    for (let p = 0; p < n; p++) for (let q = p + 1; q < n; q++) fuera += a[p][q] ** 2;
    if (fuera < 1e-30) break;
    for (let p = 0; p < n; p++)
      for (let q = p + 1; q < n; q++) {
        if (a[p][q] === 0) continue;
        const th = (a[q][q] - a[p][p]) / (2 * a[p][q]);
        const t = Math.sign(th || 1) / (Math.abs(th) + Math.sqrt(th * th + 1));
        const c = 1 / Math.sqrt(t * t + 1);
        const s = t * c;
        for (let k = 0; k < n; k++) {
          const akp = a[k][p], akq = a[k][q];
          a[k][p] = c * akp - s * akq;
          a[k][q] = s * akp + c * akq;
        }
        for (let k = 0; k < n; k++) {
          const apk = a[p][k], aqk = a[q][k];
          a[p][k] = c * apk - s * aqk;
          a[q][k] = s * apk + c * aqk;
        }
        for (let k = 0; k < n; k++) {
          const vkp = V[k][p], vkq = V[k][q];
          V[k][p] = c * vkp - s * vkq;
          V[k][q] = s * vkp + c * vkq;
        }
      }
  }
  const orden = [...Array(n).keys()].sort((i, j) => a[i][i] - a[j][j]);
  return { valores: orden.map((i) => a[i][i]), vectores: orden.map((i) => V.map((f) => f[i])) };
}

/**
 * Forma canónica de un modo (la de generar_f04.jl): dividido por su máximo
 * valor absoluto y con la primera componente significativa positiva.
 */
export function modoCanonico(m) {
  const mx = Math.max(...m.map(Math.abs));
  const v = m.map((x) => x / mx);
  const k = v.findIndex((x) => Math.abs(x) > 1e-6);
  const s = Math.sign(v[k]);
  return v.map((x) => (Math.abs(x) <= 1e-10 ? 0 : s * x));
}

/** Diagnóstico de la rigidez reducida (como diagnosticar_rigidez de FIM.jl). */
export function diagnosticar(K, prescritos) {
  const n = K.length;
  const libres = [];
  for (let g = 1; g <= n; g++) if (!prescritos.includes(g)) libres.push(g);
  const nl = libres.length;
  const tol = 100 * Math.max(nl, 1) * EPS;
  const sinRigidez = libres.filter((g) => K[g - 1][g - 1] === 0);
  if (nl === 0) return { libres, sinRigidez, rango: 0, mecanismo: false, condicion: 1, modo: null };
  if (sinRigidez.length > 0) {
    const modo = new Array(n).fill(0);
    modo[sinRigidez[0] - 1] = 1;
    return { libres, sinRigidez, rango: nl - sinRigidez.length, mecanismo: true, condicion: Infinity, modo };
  }
  const s = libres.map((g) => 1 / Math.sqrt(K[g - 1][g - 1]));
  const Kt = libres.map((gi, a) => libres.map((gj, b) => s[a] * K[gi - 1][gj - 1] * s[b]));
  const { valores, vectores } = autoSimetrica(Kt);
  const lmax = valores[nl - 1];
  const nulos = valores.filter((l) => l <= tol * lmax).length;
  const rango = nl - nulos;
  let modo = null;
  if (nulos > 0) {
    const m = new Array(n).fill(0);
    libres.forEach((g, a) => (m[g - 1] = s[a] * vectores[0][a]));
    modo = modoCanonico(m);
  }
  return {
    libres, sinRigidez, rango, mecanismo: nulos > 0,
    condicion: nulos > 0 ? Infinity : lmax / valores[0], modo,
  };
}

/** Resuelve K_LL u_L = f_L (apoyos fijos, u_P = 0) por Cholesky; r = K u − f. */
export function resolverCelosia(K, f, libres) {
  const n = K.length;
  const nl = libres.length;
  const Lc = ceros(nl, nl);
  for (let i = 0; i < nl; i++)
    for (let j = 0; j <= i; j++) {
      let suma = K[libres[i] - 1][libres[j] - 1];
      for (let k = 0; k < j; k++) suma -= Lc[i][k] * Lc[j][k];
      if (i === j) {
        if (!(suma > 0)) throw new Error("K_LL no es definida positiva");
        Lc[i][i] = Math.sqrt(suma);
      } else Lc[i][j] = suma / Lc[j][j];
    }
  const y = new Array(nl).fill(0);
  for (let i = 0; i < nl; i++) {
    let suma = f[libres[i] - 1];
    for (let k = 0; k < i; k++) suma -= Lc[i][k] * y[k];
    y[i] = suma / Lc[i][i];
  }
  const x = new Array(nl).fill(0);
  for (let i = nl - 1; i >= 0; i--) {
    let suma = y[i];
    for (let k = i + 1; k < nl; k++) suma -= Lc[k][i] * x[k];
    x[i] = suma / Lc[i][i];
  }
  const u = new Array(n).fill(0);
  libres.forEach((g, a) => (u[g - 1] = x[a]));
  const r = K.map((fila, i) => fila.reduce((acc, kij, j) => acc + kij * u[j], 0) - f[i]);
  return { u, r };
}

/** Axil de una barra: N = (EA/L)(ū_j − ū_i), N > 0 a tracción. */
export function axilBarra(ex, ey, E, A, ue) {
  const { L, c, s } = geometriaBarra(ex, ey);
  return ((E * A) / L) * (c * (ue[2] - ue[0]) + s * (ue[3] - ue[1]));
}

/**
 * Análisis completo de una configuración de la celosía: {barras, prescritos}.
 * `modelo` = {coord, conect, E, A, f} (de f04.json: celosia).
 */
export function analizarCelosia(modelo, { barras, prescritos }) {
  const { K, quien } = ensamblarCelosia(modelo, barras);
  const d = diagnosticar(K, prescritos);
  const salida = { ...d, K, quien, barras, prescritos };
  if (d.mecanismo) return salida;
  const { u, r } = resolverCelosia(K, modelo.f, d.libres);
  const N = [0, 0, 0];
  for (const e of barras) {
    const nodos = modelo.conect[e - 1];
    const ex = nodos.map((k) => modelo.coord[k - 1][0]);
    const ey = nodos.map((k) => modelo.coord[k - 1][1]);
    N[e - 1] = axilBarra(ex, ey, modelo.E, modelo.A[e - 1], gdlBarra(nodos).map((g) => u[g - 1]));
  }
  return { ...salida, u, r, N };
}

/** Modelo de la celosía a partir del bloque `celosia` de f04.json. */
export function modeloDesdeReferencia(cel) {
  const f = new Array(2 * cel.coord.length).fill(0);
  f[cel.gdl_uy_nudo3 - 1] = -cel.P_kN * 1e3;
  return { coord: cel.coord, conect: cel.conect, E: cel.E, A: cel.A, f };
}

/** Nombre legible de un gdl: «nudo 3, u_Y». */
export const nombreGdl = (g) => `nudo ${Math.ceil(g / 2)}, u${g % 2 === 1 ? "X" : "Y"}`;

/**
 * Texto de diagnóstico para la lectura accesible del interactivo (sin la
 * palabra inicial «Mecanismo»/«Estructura estable», que pone la página).
 */
export function explicar(res) {
  const n = res.libres.length;
  if (!res.mecanismo) return `K_LL (${n}×${n}) tiene rango completo (${res.rango}).`;
  if (res.sinRigidez.length > 0)
    return `${res.sinRigidez.map(nombreGdl).join("; ")} sin rigidez (K_ii = 0): ninguna barra ni apoyo lo restringe.`;
  const partes = res.modo
    .map((x, i) => [x, i + 1])
    .filter(([x]) => Math.abs(x) > 1e-6)
    .map(([x, g]) => `${nombreGdl(g)}: ${x.toFixed(3).replace(".", ",").replace("-", "−")}`);
  return `K_LL (${n}×${n}) tiene rango ${res.rango}. Modo sin deformación: ${partes.join("; ")}.`;
}
