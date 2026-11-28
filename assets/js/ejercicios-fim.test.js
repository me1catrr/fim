// Pruebas de las ampliaciones de FIM sobre el motor de ejercicios: notación
// científica con coma, unidades, diagnóstico de errores esperados y casos de
// entrada no válida, límites, Enter, reintento y reinicio. Código original de FIM.
import test from "node:test";
import assert from "node:assert/strict";
import {
  parseNumero, parseCantidad, convertir, leerRespuesta, diagnosticar, mensajeEntrada,
  evaluarNumerico, margenTolerancia, estadoDesdeJSON, normalizarUnidad,
} from "./ejercicios-core.js";
import { montar, crearAlmacen } from "./ejercicios.js";
import { DocumentoFalso, AlmacenamientoFalso, construirEjercicio } from "./test/dom-falso.js";

// ---------------------------------------------------------------------------
// Núcleo
// ---------------------------------------------------------------------------

test("parseNumero: notación científica escrita con coma decimal", () => {
  for (const s of ["3,07·10^-2", "3,07×10^−2", "3,07 x 10^-2", "3,07*10^-2", "3,07·10⁻²", "3,07e-2", "0,0307"]) {
    assert.ok(Math.abs(parseNumero(s) - 0.0307) < 1e-15, s);
  }
  assert.equal(parseNumero("−2,5·10^3"), -2500);
  assert.equal(parseNumero("1 500"), 1500, "espacio fino como separador visual");
});

test("parseNumero: rechaza ambigüedades y basura", () => {
  for (const s of ["", "  ", "abc", "1.000,5", "1,2,3", "3,07·10^", "--2", "1e", "∞"]) {
    assert.ok(Number.isNaN(parseNumero(s)), JSON.stringify(s));
  }
});

test("parseCantidad y normalizarUnidad: tabla cerrada con alias", () => {
  assert.deepEqual(parseCantidad("12,5 kN"), { valor: 12.5, unidad: "kN" });
  assert.deepEqual(parseCantidad("2,5e3 N"), { valor: 2500, unidad: "N" });
  assert.deepEqual(parseCantidad("3 N/mm²"), { valor: 3, unidad: "MPa" });
  assert.deepEqual(parseCantidad("−4,2 kNm"), { valor: -4.2, unidad: "kN·m" });
  assert.deepEqual(parseCantidad("45°"), { valor: 45, unidad: "°" });
  assert.equal(parseCantidad("12 cm").unidadDesconocida, "cm");
  assert.equal(normalizarUnidad("parsec"), null);
});

test("convertir: misma magnitud sí, magnitudes distintas no", () => {
  assert.equal(convertir(12500, "N", "kN"), 12.5);
  assert.equal(convertir(250, "MPa", "GPa"), 0.25);
  assert.ok(Math.abs(convertir(180, "°", "rad") - Math.PI) < 1e-12);
  assert.ok(Number.isNaN(convertir(1, "kN", "m")));
});

test("leerRespuesta: motivos de entrada no válida", () => {
  assert.equal(leerRespuesta("", "kN").motivo, "vacio");
  assert.equal(leerRespuesta("doce", "kN").motivo, "no-numero");
  assert.equal(leerRespuesta("12 kg", "kN").motivo, "unidad-desconocida");
  assert.equal(leerRespuesta("12 MPa", "kN").motivo, "unidad-incompatible");
  assert.deepEqual(leerRespuesta("12500 N", "kN"), { valido: true, valor: 12.5 });
  assert.deepEqual(leerRespuesta("12,5", "kN"), { valido: true, valor: 12.5 }, "sin unidad: la esperada");
  assert.match(mensajeEntrada({ motivo: "unidad-incompatible", unidad: "MPa" }, "kN"), /no es una unidad/);
  assert.match(mensajeEntrada({ motivo: "no-numero" }), /coma decimal/);
});

test("tolerancias: el borde del margen cuenta como acierto y un poco más no", () => {
  const m = margenTolerancia(100, { tolrel: 0.01 });
  assert.equal(m, 1);
  assert.ok(evaluarNumerico(101, 100, { tolrel: 0.01 }).ok);
  assert.ok(!evaluarNumerico(101.01, 100, { tolrel: 0.01 }).ok);
  assert.ok(evaluarNumerico(1e-9, 0, {}).ok, "esperado 0 con tolerancia mínima");
  assert.ok(evaluarNumerico(2.1e11, 2.1e11, { tolrel: 1e-6 }).ok, "valores grandes");
  assert.ok(evaluarNumerico(3.5e-12, 3.5e-12, { tolrel: 1e-6 }).ok, "valores pequeños");
});

test("diagnosticar: signo, unidades, factor, valor concreto y ninguno", () => {
  const casos = [
    { caso: "signo", texto: "s" },
    { caso: "unidades", texto: "u" },
    { caso: "factor", factor: "2", texto: "f" },
    { caso: "valor", valor: "7,5", texto: "v" },
  ];
  const tol = { tolrel: 0.01 };
  assert.equal(diagnosticar(-12.5, 12.5, casos, tol).caso, "signo");
  assert.equal(diagnosticar(12500, 12.5, casos, tol).caso, "unidades");
  assert.equal(diagnosticar(0.0125, 12.5, casos, tol).caso, "unidades");
  assert.equal(diagnosticar(25, 12.5, casos, tol).caso, "factor");
  assert.equal(diagnosticar(7.5, 12.5, casos, tol).caso, "valor");
  assert.equal(diagnosticar(13.9, 12.5, casos, tol), null);
  assert.equal(diagnosticar(NaN, 12.5, casos, tol), null);
  assert.equal(diagnosticar(0, 0, [{ caso: "signo" }], tol), null, "signo no aplica si esperado = 0");
});

test("estadoDesdeJSON conserva el diagnóstico solo si es válido", () => {
  assert.equal(estadoDesdeJSON('{"diagnostico":2}').diagnostico, 2);
  assert.equal(estadoDesdeJSON('{"diagnostico":"x"}').diagnostico, null);
});

// ---------------------------------------------------------------------------
// Interfaz (DOM falso)
// ---------------------------------------------------------------------------

function entorno() {
  const doc = new DocumentoFalso();
  const storage = new AlmacenamientoFalso();
  return { doc, storage, almacen: crearAlmacen(storage) };
}
const boton = (el, texto) => el.querySelectorAll(".ej-boton").find((b) => b.textContent.startsWith(texto));
const resultado = (el) => el.querySelector(".ej-resultado");
const campo = (el) => el._descendientes().find((n) => n.tagName === "INPUT");
const visibles = (el) => el.querySelectorAll(".ej-diagnostico").filter((d) => d.classList.contains("visible")).map((d) => d.dataset.caso);

function ejercicioConUnidades(doc) {
  return construirEjercicio(doc, {
    id: "t-u", tipo: "numerico", attrs: { respuesta: "12.5", tolrel: "0.01", unidad: "kN", intentos: "6" },
    diagnosticos: [
      { caso: "signo", texto: "Signo cambiado" },
      { caso: "unidades", texto: "Unidades" },
      { caso: "factor", factor: 2, texto: "Factor 2" },
      { caso: "otro", texto: "Revisa paso a paso" },
    ],
    solucion: "12,5 kN",
  });
}

test("numérico con unidades: equivalencia en otra unidad, incompatibles sin gastar intento", () => {
  const { doc, almacen } = entorno();
  const el = ejercicioConUnidades(doc);
  const m = montar(el, doc, almacen);
  campo(el).value = "";
  boton(el, "Comprobar").click();
  assert.match(resultado(el).textContent, /Escribe tu respuesta/);
  campo(el).value = "12,5 MPa";
  boton(el, "Comprobar").click();
  assert.match(resultado(el).textContent, /no es una unidad/);
  campo(el).value = "12 kg";
  boton(el, "Comprobar").click();
  assert.match(resultado(el).textContent, /No reconozco la unidad/);
  assert.equal(m.estado().intentos, 0, "las entradas no válidas no gastan intentos");
  campo(el).value = "12 500 N";
  boton(el, "Comprobar").click();
  assert.match(resultado(el).textContent, /Correcto/);
});

test("diagnóstico específico según el error y genérico si no se reconoce", () => {
  const { doc, almacen } = entorno();
  const el = ejercicioConUnidades(doc);
  montar(el, doc, almacen);
  const probar = (valor) => { campo(el).value = valor; boton(el, "Comprobar").click(); return visibles(el); };
  assert.deepEqual(probar("−12,5"), ["signo"]);
  assert.match(resultado(el).textContent, /diagnóstico/);
  assert.deepEqual(probar("12500"), ["unidades"], "12 500 sin unidad se lee en kN: factor 10³");
  assert.deepEqual(probar("25"), ["factor"]);
  assert.deepEqual(probar("13,9"), ["otro"]);
  assert.deepEqual(probar("12,5"), [], "al acertar desaparece el diagnóstico");
  assert.match(resultado(el).textContent, /Correcto/);
});

test("Enter comprueba, reiniciar limpia y el diagnóstico sobrevive a recargar", () => {
  const { doc, almacen } = entorno();
  const el = ejercicioConUnidades(doc);
  montar(el, doc, almacen);
  campo(el).value = "-12,5";
  campo(el).dispatch("keydown", { key: "Enter" });
  assert.deepEqual(visibles(el), ["signo"]);
  // «recargar»: nuevo DOM con el mismo almacén
  const { doc: doc2 } = entorno();
  const el2 = ejercicioConUnidades(doc2);
  montar(el2, doc2, almacen);
  assert.deepEqual(visibles(el2), ["signo"]);
  boton(el2, "Reiniciar").click();
  assert.deepEqual(visibles(el2), []);
  assert.equal(resultado(el2).textContent, "");
  assert.equal(campo(el2).value, "");
});

test("intentos agotados: se muestra la solución y no se puede seguir comprobando", () => {
  const { doc, almacen } = entorno();
  const el = construirEjercicio(doc, {
    id: "t-ag", tipo: "numerico", attrs: { respuesta: "1", tol: "0.1", intentos: "2" }, solucion: "1",
  });
  montar(el, doc, almacen);
  for (const v of ["5", "6"]) { campo(el).value = v; boton(el, "Comprobar").click(); }
  assert.match(resultado(el).textContent, /agotado/);
  assert.equal(boton(el, "Comprobar").disabled, true);
  assert.ok(el.querySelector(".ej-solucion").classList.contains("visible"));
});

test("el campo numérico tiene etiqueta accesible y el resultado es región viva", () => {
  const { doc, almacen } = entorno();
  const el = ejercicioConUnidades(doc);
  montar(el, doc, almacen);
  assert.match(campo(el).getAttribute("aria-label"), /Tu respuesta en kN/);
  assert.equal(resultado(el).getAttribute("aria-live"), "polite");
  assert.equal(resultado(el).getAttribute("role"), "status");
});

// ---------------------------------------------------------------------------
// Microevaluación (directriz del 2026-11-28)
// ---------------------------------------------------------------------------

test("predecir → experimentar: el interactivo queda bloqueado hasta fijar la predicción", () => {
  const { doc, almacen } = entorno();
  const el = construirEjercicio(doc, { id: "t-pred-d", tipo: "prediccion", attrs: { desbloquea: "inter" }, solucion: "x" });
  const inter = doc.createElement("div"); inter.setAttribute("id", "inter"); doc.body.append(inter);
  montar(el, doc, almacen);
  assert.ok(inter.classList.contains("fim-bloqueado"));
  assert.ok(inter.hasAttribute("inert"));
  assert.ok(doc.querySelector(".fim-aviso-bloqueo"), "aviso textual, no solo atenuado");
  const ta = el._descendientes().find((n) => n.tagName === "TEXTAREA");
  ta.value = "Se duplica";
  boton(el, "Fijar").click();
  assert.ok(!inter.classList.contains("fim-bloqueado"));
  assert.ok(!inter.hasAttribute("inert"));
  assert.equal(doc.querySelector(".fim-aviso-bloqueo"), null);
  boton(el, "Reiniciar").click();
  assert.ok(inter.classList.contains("fim-bloqueado"), "reiniciar vuelve a pedir la predicción");
});

test("sin puntuaciones: el acierto no muestra el número de intentos", () => {
  const { doc, almacen } = entorno();
  const el = construirEjercicio(doc, { id: "t-sin", tipo: "numerico", attrs: { respuesta: "2", tol: "0.01" }, solucion: "2" });
  montar(el, doc, almacen);
  for (const v of ["5", "6", "7", "2"]) { campo(el).value = v; boton(el, "Comprobar").click(); }
  assert.equal(resultado(el).textContent, "✔ Correcto.");
  assert.equal(boton(el, "Comprobar").disabled, true, "resuelto");
});
