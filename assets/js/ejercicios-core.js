// Lógica pura de los ejercicios (sin DOM): corrección, unidades, diagnóstico y
// estado. Se prueba en ejercicios-core.test.js; la interfaz está en ejercicios.js.
//
// Adaptado de resistencia@3b2d487, recursos/js/ejercicios-core.js
// (MIT, © 2026 Rafael Castro Triguero). Cambios en FIM: notación científica con
// coma decimal («3,07·10^-2»), unidades SI con conversión, diagnóstico de
// errores esperados y clave de almacenamiento propia. Registro en
// planificacion/procedencia.md.

const SUPERINDICES = { "⁰": "0", "¹": "1", "²": "2", "³": "3", "⁴": "4", "⁵": "5", "⁶": "6", "⁷": "7", "⁸": "8", "⁹": "9", "⁻": "-", "⁺": "+" };

/**
 * Convierte texto en número. Admite coma o punto decimal, signo menos tipográfico,
 * «1e3», y notación científica escrita: «3,07·10^-2», «3,07×10^−2», «3,07 x 10^-2»,
 * «3,07*10^-2», «3,07·10⁻²». Devuelve NaN si no es un número (no admite
 * separadores de millares: «1.000» sería ambiguo).
 */
export function parseNumero(texto) {
  if (typeof texto === "number") return texto;
  if (typeof texto !== "string") return NaN;
  let t = texto.trim().replace(/[−–]/g, "-").replace(/[\s\u00A0\u202F]+/g, "");
  t = t.replace(/[⁰¹²³⁴⁵⁶⁷⁸⁹⁻⁺]/g, (c) => SUPERINDICES[c]);
  // «a·10^b», «a×10^b», «a x 10^b», «a*10^b», «a·10b» (superíndice ya convertido)
  const m = t.match(/^([+-]?(?:\d+[.,]?\d*|[.,]\d+))(?:[·×xX*]10\^?([+-]?\d+))$/);
  if (m) t = `${m[1]}e${m[2]}`;
  if ((t.match(/,/g) || []).length > 1) return NaN;
  t = t.replace(",", ".");
  if (t === "" || !/^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$/.test(t)) return NaN;
  return Number(t);
}

/**
 * Unidades admitidas (tabla cerrada, SI). factor: valor en la unidad base de la
 * magnitud. Los alias normalizan escrituras habituales.
 */
export const UNIDADES = {
  N: { magnitud: "fuerza", factor: 1 },
  kN: { magnitud: "fuerza", factor: 1e3 },
  m: { magnitud: "longitud", factor: 1 },
  mm: { magnitud: "longitud", factor: 1e-3 },
  Pa: { magnitud: "tension", factor: 1 },
  MPa: { magnitud: "tension", factor: 1e6 },
  GPa: { magnitud: "tension", factor: 1e9 },
  "N·m": { magnitud: "momento", factor: 1 },
  "kN·m": { magnitud: "momento", factor: 1e3 },
  rad: { magnitud: "angulo", factor: 1 },
  "°": { magnitud: "angulo", factor: Math.PI / 180 },
};

const ALIAS_UNIDAD = {
  "Nm": "N·m", "N.m": "N·m", "N*m": "N·m", "N m": "N·m",
  "kNm": "kN·m", "kN.m": "kN·m", "kN*m": "kN·m", "kN m": "kN·m",
  "N/mm2": "MPa", "N/mm²": "MPa", "deg": "°", "º": "°", "grados": "°",
};

/** Nombre canónico de una unidad o null si no está en la tabla. */
export function normalizarUnidad(u) {
  if (u === null || u === undefined) return null;
  const s = String(u).trim();
  if (s === "") return null;
  if (UNIDADES[s]) return s;
  if (ALIAS_UNIDAD[s]) return ALIAS_UNIDAD[s];
  return null;
}

/**
 * Separa «12,5 kN» en { valor: 12.5, unidad: "kN" }. Si no hay unidad,
 * unidad = null. Si la unidad no está en la tabla, unidadDesconocida = texto.
 */
export function parseCantidad(texto) {
  if (typeof texto === "number") return { valor: texto, unidad: null };
  const s = String(texto ?? "").trim();
  const directo = parseNumero(s);
  if (Number.isFinite(directo)) return { valor: directo, unidad: null };
  // Unidad conocida al final (la más larga primero: «kN·m» antes que «m»).
  const nombres = [...Object.keys(UNIDADES), ...Object.keys(ALIAS_UNIDAD)].sort((a, b) => b.length - a.length);
  for (const u of nombres) {
    if (s.endsWith(u)) {
      const valor = parseNumero(s.slice(0, s.length - u.length));
      if (Number.isFinite(valor)) return { valor, unidad: normalizarUnidad(u) };
    }
  }
  // Número seguido de algo que no es una unidad de la tabla.
  const m = s.match(/^(.*?\d)\s+(\S.*)$/) || s.match(/^(.*?\d)([A-Za-zµ°º].*)$/);
  if (m && Number.isFinite(parseNumero(m[1]))) {
    return { valor: parseNumero(m[1]), unidad: null, unidadDesconocida: m[2].trim() };
  }
  return { valor: NaN, unidad: null };
}

/** Convierte un valor entre unidades de la misma magnitud; NaN si no es posible. */
export function convertir(valor, de, a) {
  const ud = UNIDADES[normalizarUnidad(de)];
  const ua = UNIDADES[normalizarUnidad(a)];
  if (!ud || !ua || ud.magnitud !== ua.magnitud) return NaN;
  return (valor * ud.factor) / ua.factor;
}

/**
 * Lee la respuesta del alumnado y la expresa en la unidad esperada.
 * Devuelve { valido, valor, motivo } con motivo en
 * "vacio" | "no-numero" | "unidad-desconocida" | "unidad-incompatible".
 */
export function leerRespuesta(texto, unidadEsperada) {
  if (String(texto ?? "").trim() === "") return { valido: false, motivo: "vacio" };
  const c = parseCantidad(texto);
  if (!Number.isFinite(c.valor)) return { valido: false, motivo: "no-numero" };
  if (c.unidadDesconocida) return { valido: false, motivo: "unidad-desconocida", unidad: c.unidadDesconocida };
  if (c.unidad === null || !unidadEsperada) return { valido: true, valor: c.valor };
  const v = convertir(c.valor, c.unidad, unidadEsperada);
  if (!Number.isFinite(v)) return { valido: false, motivo: "unidad-incompatible", unidad: c.unidad };
  return { valido: true, valor: v };
}

/**
 * Compara una respuesta numérica con la esperada.
 * - tol:    tolerancia absoluta.
 * - tolrel: tolerancia relativa (fracción de |esperado|).
 * Si se dan ambas vale la mayor. Con esperado = 0 la tolerancia relativa no tiene
 * sentido (daría 0), así que se exige una tolerancia absoluta y, si no se da,
 * se usa 1e-9. Sin ninguna tolerancia se usa 1 % relativo.
 */
export function margenTolerancia(esperado, { tol, tolrel } = {}) {
  const tolAbs = Number.isFinite(tol) ? tol : null;
  const tolRel = Number.isFinite(tolrel) ? tolrel : null;
  let margen;
  if (tolAbs === null && tolRel === null) margen = 0.01 * Math.abs(esperado);
  else margen = Math.max(tolAbs ?? 0, tolRel === null ? 0 : tolRel * Math.abs(esperado));
  if (esperado === 0) margen = Math.max(tolAbs ?? 0, 1e-9);
  return margen;
}

export function coincide(x, objetivo, margen) {
  return Math.abs(x - objetivo) <= margen * (1 + 1e-9) + 1e-12;
}

export function evaluarNumerico(usuario, esperado, tolerancias = {}) {
  const x = typeof usuario === "number" ? usuario : parseNumero(usuario);
  if (!Number.isFinite(x)) return { valido: false, ok: false, error: NaN };
  const margen = margenTolerancia(esperado, tolerancias);
  const error = Math.abs(x - esperado);
  return { valido: true, ok: coincide(x, esperado, margen), error };
}

/**
 * Diagnóstico de un resultado numérico erróneo frente a errores esperados.
 * casos: [{ caso: "signo" | "unidades" | "factor" | "valor", factor?, valor?, texto }]
 * - signo:    el valor coincide con −esperado (convenio de signos, orientación).
 * - unidades: coincide con esperado·10^(±3k), k = 1, 2, 3 (mm/m, kN/N, MPa/Pa…).
 * - factor:   coincide con esperado·factor (por ejemplo 2 o 0,5).
 * - valor:    coincide con un resultado erróneo concreto (ejes local/global…).
 * Se usa la misma tolerancia que la respuesta, escalada al valor comparado.
 * Devuelve el primer caso que coincide o null.
 */
export function diagnosticar(x, esperado, casos, tolerancias = {}) {
  if (!Number.isFinite(x) || !Array.isArray(casos)) return null;
  const prueba = (objetivo) =>
    Number.isFinite(objetivo) && coincide(x, objetivo, margenTolerancia(objetivo, tolerancias));
  for (const c of casos) {
    if (c.caso === "signo" && esperado !== 0 && prueba(-esperado)) return c;
    if (c.caso === "unidades") {
      for (const k of [1, 2, 3]) {
        if (prueba(esperado * 10 ** (3 * k)) || prueba(esperado * 10 ** (-3 * k))) return c;
      }
    }
    if (c.caso === "factor" && prueba(esperado * parseNumero(String(c.factor)))) return c;
    if (c.caso === "valor" && prueba(parseNumero(String(c.valor)))) return c;
  }
  return null;
}

/** Mensaje para una entrada no válida. */
export function mensajeEntrada(lectura, unidadEsperada) {
  switch (lectura.motivo) {
    case "vacio": return "Escribe tu respuesta antes de comprobar.";
    case "no-numero": return "Escribe un número: admite coma decimal y notación como 3,07·10^-2.";
    case "unidad-desconocida": return `No reconozco la unidad «${lectura.unidad}». Usa, por ejemplo, ${unidadEsperada || "N, kN, mm, MPa"}.`;
    case "unidad-incompatible": return `«${lectura.unidad}» no es una unidad de la magnitud pedida${unidadEsperada ? ` (${unidadEsperada})` : ""}.`;
    default: return "Respuesta no válida.";
  }
}



/** «2» → {2}; «1,3» → {1,3}. Los índices empiezan en 1. */
export function parseIndices(texto) {
  const s = new Set();
  for (const p of String(texto ?? "").split(",")) {
    const n = Number.parseInt(p.trim(), 10);
    if (Number.isInteger(n) && n > 0) s.add(n);
  }
  return s;
}

/** Compara dos conjuntos de índices. */
export function evaluarOpciones(seleccion, correctas) {
  const sel = new Set(seleccion);
  const ok = sel.size === correctas.size && [...sel].every((i) => correctas.has(i));
  const sobran = [...sel].filter((i) => !correctas.has(i));
  const faltan = [...correctas].filter((i) => !sel.has(i));
  return { ok, sobran, faltan };
}

/** Verdadero/falso: la respuesta esperada es «v» o «f». */
export function evaluarVF(respuesta, esperada) {
  const norm = (x) => String(x ?? "").trim().toLowerCase().charAt(0);
  const r = norm(respuesta);
  if (r !== "v" && r !== "f") return { valido: false, ok: false };
  return { valido: true, ok: r === norm(esperada) };
}

// ---------------------------------------------------------------------------
// Estado de un ejercicio
// ---------------------------------------------------------------------------

export function estadoInicial() {
  return { intentos: 0, resuelto: false, pistas: 0, solucionVista: false, fijada: false, respuesta: null, diagnostico: null };
}

/** Restaura un estado guardado, descartando lo que no tenga el formato esperado. */
export function estadoDesdeJSON(texto) {
  const base = estadoInicial();
  if (!texto) return base;
  try {
    const o = JSON.parse(texto);
    return {
      intentos: Number.isInteger(o.intentos) && o.intentos >= 0 ? o.intentos : 0,
      resuelto: o.resuelto === true,
      pistas: Number.isInteger(o.pistas) && o.pistas >= 0 ? o.pistas : 0,
      solucionVista: o.solucionVista === true,
      fijada: o.fijada === true,
      respuesta: o.respuesta ?? null,
      diagnostico: Number.isInteger(o.diagnostico) && o.diagnostico >= 0 ? o.diagnostico : null,
    };
  } catch {
    return base;
  }
}

/** Registra un intento. `max` es el número máximo de intentos (0 o null: sin límite). */
export function registrarIntento(estado, ok) {
  return { ...estado, intentos: estado.intentos + 1, resuelto: estado.resuelto || ok };
}

/** ¿Se agotaron los intentos sin acertar? */
export function agotado(estado, max) {
  return Boolean(max) && !estado.resuelto && estado.intentos >= max;
}

/** ¿Se puede ya ver la solución? Tras un intento o un acierto; «oral» siempre. */
export function solucionDesbloqueada(tipo, estado, max) {
  if (tipo === "oral") return true;
  if (tipo === "prediccion") return estado.fijada;
  return estado.resuelto || estado.intentos >= 1 || agotado(estado, max);
}

/** ¿Se puede seguir comprobando? */
export function puedeIntentar(estado, max) {
  return !estado.resuelto && !agotado(estado, max);
}

export function siguientePista(estado, total) {
  return estado.pistas < total ? { ...estado, pistas: estado.pistas + 1 } : estado;
}

/** Texto de intentos restantes: «Te quedan 2 intentos.» */
export function mensajeIntentos(estado, max) {
  if (!max) return "";
  const q = max - estado.intentos;
  if (q <= 0) return "Se han agotado los intentos.";
  return q === 1 ? "Te queda 1 intento." : `Te quedan ${q} intentos.`;
}

export const PREFIJO_ALMACEN = "fim.ej.v1.";
