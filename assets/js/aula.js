// Modo aula y ayudas de la página de sesión de FIM. Código original (MIT).
//
// - Modo aula: oculta la navegación, amplía texto, ecuaciones, figuras y
//   código, y recorre la página paso a paso (figuras, ecuaciones, actividades,
//   bloques y código) con → / ← o con un mando de presentaciones (PageDown /
//   PageUp). Los atajos no actúan mientras el foco está en un control
//   (campo, botón, desplegable, deslizador…) ni con teclas modificadoras.
//   El estado se conserva al cambiar de página (sessionStorage).
// - «Abrir todas / Cerrar todas» de los bloques plegables de la hoja de ruta.
// - «Sé hacer…»: marcas personales guardadas solo en este navegador
//   (localStorage, prefijo fim.comp.v1.<capítulo>.<id>).
// Sin dependencias. La página es útil sin JavaScript: los <details> se pliegan
// solos y los botones que dependen de este código llevan `hidden`.

const CLAVE_AULA = "fim.aula.v1";
const PASOS = [
  "#quarto-document-content h2",
  "#quarto-document-content h3",
  "#quarto-document-content .quarto-figure",
  "#quarto-document-content figure:not(.quarto-figure figure)",
  "#quarto-document-content .cell-output-display",
  "#quarto-document-content div.sourceCode",
  "#quarto-document-content .ejercicio",
  "#quarto-document-content .bloque",
  "#quarto-document-content .fim-momento",
  "#quarto-document-content table",
  "#quarto-document-content p:has(> span.math.display)",
].join(",");

/** ¿La tecla debe ignorarse porque el foco está en un control interactivo? */
export function ignorarTecla(ev) {
  if (ev.defaultPrevented || ev.altKey || ev.ctrlKey || ev.metaKey) return true;
  const t = ev.target;
  if (!t || !t.closest) return false;
  return Boolean(t.closest(
    "input, textarea, select, button, summary, [contenteditable=''], [contenteditable='true'], " +
    "[role='slider'], [role='radiogroup'], [role='listbox'], [role='menu'], .ejercicio, .observablehq, .fim-interactivo",
  ));
}

/** Acción de una tecla en el modo aula: 1 (siguiente), −1 (anterior), "salir" o null. */
export function accionTecla(key) {
  if (key === "ArrowRight" || key === "PageDown" || key === " ") return 1;
  if (key === "ArrowLeft" || key === "PageUp") return -1;
  if (key === "Escape") return "salir";
  return null;
}

/** Índice del paso siguiente o anterior según la posición de los pasos en pantalla. */
export function siguientePaso(tops, dir, margen = 24) {
  if (dir > 0) {
    const i = tops.findIndex((t) => t > margen);
    return i === -1 ? tops.length - 1 : i;
  }
  let j = -1;
  tops.forEach((t, i) => { if (t < -margen) j = i; });
  return Math.max(j, 0);
}

function guardar(almacen, clave, valor) {
  try { if (valor === null) almacen.removeItem(clave); else almacen.setItem(clave, valor); } catch { /* sin almacenamiento */ }
}
function leer(almacen, clave) {
  try { return almacen.getItem(clave); } catch { return null; }
}

function visibles() {
  return [...document.querySelectorAll(PASOS)].filter((el) => el.offsetParent !== null && !el.closest(".fim-aula-barra"));
}

function montarAula() {
  const contenido = document.querySelector("#quarto-document-content");
  if (!contenido) return;

  const boton = document.createElement("button");
  boton.type = "button";
  boton.className = "fim-aula-boton";
  boton.setAttribute("aria-pressed", "false");
  boton.textContent = "Modo aula";
  boton.title = "Proyectar en clase: → y ← avanzan por figuras, ecuaciones y actividades; Esc sale";
  // En escritorio, junto a las herramientas de la barra lateral; en móvil y
  // tableta, en la barra secundaria (la lateral está plegada).
  const movil = document.querySelector(".quarto-secondary-nav .container-fluid");
  const escritorio = document.querySelector("#quarto-sidebar .sidebar-tools-main");
  const colocar = () => {
    const ancho = window.matchMedia("(max-width: 991.98px)").matches;
    const destino = (ancho ? movil : escritorio) || escritorio || movil;
    if (destino && boton.parentElement !== destino) destino.appendChild(boton);
    else if (!destino && !boton.parentElement) contenido.prepend(boton);
  };
  colocar();
  window.matchMedia("(max-width: 991.98px)").addEventListener?.("change", colocar);

  const barra = document.createElement("div");
  barra.className = "fim-aula-barra";
  barra.setAttribute("role", "toolbar");
  barra.setAttribute("aria-label", "Modo aula");
  barra.innerHTML =
    '<button type="button" data-aula="ant" aria-label="Anterior">←</button>' +
    '<button type="button" data-aula="sig" aria-label="Siguiente">→</button>' +
    '<button type="button" data-aula="pantalla">Pantalla completa</button>' +
    '<button type="button" data-aula="salir">Salir del modo aula</button>';
  document.body.appendChild(barra);

  const marcar = (el) => {
    document.querySelectorAll(".fim-aula-actual").forEach((x) => x.classList.remove("fim-aula-actual"));
    if (!el) return;
    el.classList.add("fim-aula-actual");
    el.closest("details")?.setAttribute("open", "");
    const reducido = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    el.scrollIntoView({ block: "start", behavior: reducido ? "auto" : "smooth" });
  };
  const ir = (dir) => {
    const pasos = visibles();
    if (!pasos.length) return;
    const tops = pasos.map((p) => p.getBoundingClientRect().top);
    marcar(pasos[siguientePaso(tops, dir)]);
  };
  const activar = (on) => {
    document.body.classList.toggle("fim-aula", on);
    boton.setAttribute("aria-pressed", String(on));
    guardar(window.sessionStorage, CLAVE_AULA, on ? "1" : null);
    if (!on) {
      marcar(null);
      if (document.fullscreenElement) document.exitFullscreen().catch(() => {});
    }
    window.dispatchEvent(new Event("resize"));
  };

  boton.addEventListener("click", () => activar(!document.body.classList.contains("fim-aula")));
  barra.addEventListener("click", (ev) => {
    const a = ev.target.closest("[data-aula]")?.dataset.aula;
    if (a === "sig") ir(1);
    else if (a === "ant") ir(-1);
    else if (a === "salir") activar(false);
    else if (a === "pantalla") {
      if (document.fullscreenElement) document.exitFullscreen().catch(() => {});
      else document.documentElement.requestFullscreen?.().catch(() => {});
    }
  });
  document.addEventListener("keydown", (ev) => {
    if (!document.body.classList.contains("fim-aula") || ignorarTecla(ev)) return;
    const accion = accionTecla(ev.key);
    if (accion === null) return;
    ev.preventDefault();
    if (accion === "salir") activar(false); else ir(accion);
  });
  if (leer(window.sessionStorage, CLAVE_AULA) === "1") activar(true);
}

function montarPlegado() {
  document.querySelectorAll("[data-fim-plegado]").forEach((caja) => {
    caja.hidden = false;
    const ambito = caja.closest(".fim-momento") || document;
    caja.addEventListener("click", (ev) => {
      const accion = ev.target.closest("[data-fim-plegar]")?.dataset.fimPlegar;
      if (!accion) return;
      ambito.querySelectorAll("details.fim-bloque").forEach((d) => { d.open = accion === "abrir"; });
    });
  });
}

function montarCompetencias() {
  document.querySelectorAll("[data-fim-competencias]").forEach((caja) => {
    const cap = caja.dataset.fimCompetencias;
    const clave = (id) => `fim.comp.v1.${cap}.${id}`;
    const casillas = [...caja.querySelectorAll("input[data-fim-comp]")];
    const pie = caja.querySelector(".fim-competencias-pie");
    const cuenta = caja.querySelector("[data-fim-comp-cuenta]");
    const actualizar = () => {
      const n = casillas.filter((c) => c.checked).length;
      if (cuenta) cuenta.textContent = `${n} de ${casillas.length} marcadas.`;
    };
    casillas.forEach((c) => {
      c.checked = leer(window.localStorage, clave(c.dataset.fimComp)) === "1";
      c.addEventListener("change", () => {
        guardar(window.localStorage, clave(c.dataset.fimComp), c.checked ? "1" : null);
        actualizar();
      });
    });
    caja.querySelector("[data-fim-comp-borrar]")?.addEventListener("click", () => {
      casillas.forEach((c) => { c.checked = false; guardar(window.localStorage, clave(c.dataset.fimComp), null); });
      actualizar();
    });
    if (pie) pie.hidden = false;
    actualizar();
  });
}

if (typeof document !== "undefined") {
  const iniciar = () => { montarAula(); montarPlegado(); montarCompetencias(); };
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", iniciar);
  else iniciar();
}
