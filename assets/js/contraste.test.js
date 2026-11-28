// Comprueba el contraste WCAG AA (≥ 4,5:1 para texto) de los tokens --fim-*
// declarados en fim-claro.scss y fim-oscuro.scss. Si cambias un token, avisa.
//
// Adaptado de resistencia@3b2d487, recursos/js/contraste.test.js (MIT, © 2026
// Rafael Castro Triguero). Cambios: lee las propiedades CSS --fim-* de los dos
// temas de FIM. Registro en planificacion/procedencia.md.
import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

const css = (n) => fileURLToPath(new URL(`../css/${n}`, import.meta.url));

function tokens(archivo) {
  const t = {};
  for (const m of readFileSync(css(archivo), "utf8").matchAll(/--(fim-[\w-]+):\s*(#[0-9a-fA-F]{6});/g)) {
    t[m[1]] = m[2];
  }
  return t;
}
function lum(hex) {
  const c = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255)
    .map((v) => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
  return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
}
export function contraste(a, b) {
  const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p);
  return (x + 0.05) / (y + 0.05);
}

test("contraste: valores de referencia de la fórmula", () => {
  assert.ok(Math.abs(contraste("#000000", "#ffffff") - 21) < 1e-9);
  assert.ok(Math.abs(contraste("#777777", "#ffffff") - 4.48) < 0.01);
});

const TOKENS = ["fim-ink", "fim-text", "fim-muted", "fim-accent", "fim-sun", "fim-surface", "fim-card",
  "fim-border", "fim-ok", "fim-mal", "fim-sobre-acento", "fim-violeta", "fim-accent-soft"];

for (const archivo of ["fim-claro.scss", "fim-oscuro.scss"]) {
  const t = tokens(archivo);
  test(`${archivo}: define todos los tokens`, () => {
    for (const k of TOKENS) assert.ok(t[k], `falta --${k}`);
  });
  test(`${archivo}: texto y acentos legibles sobre tarjeta y superficie (≥ 4,5)`, () => {
    for (const fondo of ["fim-card", "fim-surface"]) {
      for (const fg of ["fim-ink", "fim-text", "fim-muted", "fim-accent", "fim-ok", "fim-mal", "fim-violeta"]) {
        const c = contraste(t[fg], t[fondo]);
        assert.ok(c >= 4.5, `${archivo}: ${fg} sobre ${fondo} = ${c.toFixed(2)}`);
      }
    }
  });
  test(`${archivo}: entregable (acento sobre su fondo suave) legible (≥ 4,5)`, () => {
    const c = contraste(t["fim-accent"], t["fim-accent-soft"]);
    assert.ok(c >= 4.5, `${archivo}: fim-accent sobre fim-accent-soft = ${c.toFixed(2)}`);
  });
  test(`${archivo}: texto sobre botones de acento (≥ 4,5)`, () => {
    const c = contraste(t["fim-sobre-acento"], t["fim-accent"]);
    assert.ok(c >= 4.5, `${archivo}: fim-sobre-acento sobre fim-accent = ${c.toFixed(2)}`);
  });
  test(`${archivo}: el borde se distingue de la tarjeta (≥ 1,2)`, () => {
    assert.ok(contraste(t["fim-border"], t["fim-card"]) >= 1.2);
  });
}
