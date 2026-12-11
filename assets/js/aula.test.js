// Pruebas de las funciones puras del modo aula (assets/js/aula.js).
import test from "node:test";
import assert from "node:assert/strict";
import { accionTecla, ignorarTecla, siguientePaso } from "./aula.js";

test("teclas del modo aula y del mando de presentaciones", () => {
  assert.equal(accionTecla("ArrowRight"), 1);
  assert.equal(accionTecla("PageDown"), 1);
  assert.equal(accionTecla(" "), 1);
  assert.equal(accionTecla("ArrowLeft"), -1);
  assert.equal(accionTecla("PageUp"), -1);
  assert.equal(accionTecla("Escape"), "salir");
  assert.equal(accionTecla("a"), null);
});

test("los atajos no actúan sobre controles ni con modificadores", () => {
  const objetivo = (dentro) => ({ closest: () => (dentro ? {} : null) });
  assert.equal(ignorarTecla({ target: objetivo(true) }), true, "foco en un control");
  assert.equal(ignorarTecla({ target: objetivo(false) }), false, "foco en el texto");
  assert.equal(ignorarTecla({ target: objetivo(false), ctrlKey: true }), true);
  assert.equal(ignorarTecla({ target: objetivo(false), metaKey: true }), true);
  assert.equal(ignorarTecla({ target: objetivo(false), defaultPrevented: true }), true);
});

test("siguiente y anterior según la posición en pantalla", () => {
  const tops = [-900, -300, -10, 120, 600];
  assert.equal(siguientePaso(tops, 1), 3, "el primero por debajo del margen superior");
  assert.equal(siguientePaso(tops, -1), 1, "el último que ya quedó por encima");
  assert.equal(siguientePaso([-50, -20], 1), 1, "al final se queda en el último");
  assert.equal(siguientePaso([100, 300], -1), 0, "al principio se queda en el primero");
});
