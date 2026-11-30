// Pruebas funcionales en un navegador REAL sobre la página renderizada por Quarto
// (_book-pruebas/pruebas/componentes.html, perfil «pruebas»).
//
// Lanza Chrome en modo headless, lo controla por el protocolo DevTools con el
// WebSocket nativo de Node (≥ 22) y sirve el sitio por HTTP local. Sin dependencias.
// Comprueba: respuestas correctas e incorrectas, entradas vacías y no numéricas,
// unidades, diagnóstico, reintento y reinicio, teclado (Enter, Tab, foco visible),
// etiquetas accesibles, regiones vivas, consola sin errores y que los componentes
// locales no piden recursos externos.
//
// Además recorre el LIBRO publicado (_book/, o FIM_LIBRO) y revisa cada página con
// OJS, ejercicios, figuras con niveles o interactivos; la lista sale del propio
// HTML, no hay que mantenerla. Comprobaciones genéricas por página: consola sin
// errores, recursos externos solo de ADR-013, ninguna celda OJS en error,
// ejercicios montados, selector de niveles, interactivos montados y destinos de
// «desbloquea» inertes hasta predecir. Si no hay _book/, se omite con un aviso.
//
// Uso: node scripts/revisar_componentes.mjs [directorio del sitio]
// Variable CHROME_PATH para indicar el navegador. Código original de FIM (MIT);
// el patrón «servidor + DevTools» se inspira en resistencia/scripts/lib/navegador.mjs.
import { spawn, spawnSync } from "node:child_process";
import { createServer } from "node:http";
import { readFile, stat } from "node:fs/promises";
import { existsSync, mkdtempSync, rmSync, readdirSync, readFileSync, statSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve, extname, relative } from "node:path";
import { fileURLToPath } from "node:url";
import { estadoDesdeValores, lecturas, principalesPlano, textoMicro } from "../assets/js/roseta-core.js";

const RAIZ = fileURLToPath(new URL("..", import.meta.url));
const SITIO = resolve(process.argv[2] ?? join(RAIZ, "_book-pruebas"));
// Libro publicado: se recorren sus páginas con interactivos (si se ha renderizado).
const LIBRO = resolve(process.env.FIM_LIBRO ?? join(RAIZ, "_book"));
const ADMITIDOS = [
  /^https:\/\/cdn\.jsdelivr\.net\/npm\/(@observablehq\/|d3@|htl@|marked@|mathjax@|@mathjax\/)/,  // OJS y MathJax (con sus fuentes matemáticas)
  /^https:\/\/cdnjs\.cloudflare\.com\/polyfill\//,
];
// Mide el desbordamiento horizontal a 375 px y nombra los elementos culpables
// (los más externos que salen de la columna fuera de un contenedor con scroll).
const MEDIR_DESBORDE = `(() => {
  const d = document.documentElement, lim = d.clientWidth;
  const conScroll = (e) => { for (let p = e.parentElement; p; p = p.parentElement) {
    const o = getComputedStyle(p).overflowX; if (o === 'auto' || o === 'scroll' || o === 'hidden') return true; } return false; };
  const fuera = [...document.querySelectorAll('body *')].filter((e) => { const r = e.getBoundingClientRect();
    return r.width > 0 && r.right > lim + 1 && !conScroll(e) && !e.closest('header') && e.id !== 'quarto-sidebar-glass'; });
  const culpables = fuera.filter((e) => !fuera.includes(e.parentElement)).slice(0, 4)
    .map((e) => e.tagName.toLowerCase() + (e.className && typeof e.className === 'string' ? '.' + e.className.trim().split(/\\s+/).slice(0, 2).join('.') : '')
      + ' (' + Math.round(e.getBoundingClientRect().right) + ' px): ' + (e.textContent || '').trim().slice(0, 40));
  return { inner: innerWidth, client: lim, scroll: d.scrollWidth, culpables };
})()`;

// Marcas en el HTML de una página con algo que ejecutar en el navegador.
const MARCAS_INTERACTIVAS = [/ojs-module-contents/, /class="ejercicio[\s"]/, /data-niveles=/, /data-fim-interactivo=/];

/** Páginas HTML del libro con interactivos, ejercicios o figuras con niveles (ruta relativa). */
export function paginasInteractivas(dir) {
  const salida = [];
  const recorrer = (d) => {
    for (const nombre of readdirSync(d).sort()) {
      const ruta = join(d, nombre);
      if (statSync(ruta).isDirectory()) {
        if (nombre !== "site_libs") recorrer(ruta);
      } else if (nombre.endsWith(".html")) {
        const html = readFileSync(ruta, "utf8");
        if (MARCAS_INTERACTIVAS.some((m) => m.test(html))) salida.push(relative(dir, ruta).split("\\").join("/"));
      }
    }
  };
  if (existsSync(dir)) recorrer(dir);
  return salida;
}
const MIME = { ".html": "text/html; charset=utf-8", ".css": "text/css", ".js": "text/javascript",
  ".json": "application/json", ".svg": "image/svg+xml", ".png": "image/png", ".jpg": "image/jpeg",
  ".woff2": "font/woff2", ".woff": "font/woff" };
const dormir = (ms) => new Promise((r) => setTimeout(r, ms));

function servidor(dir) {
  return new Promise((res) => {
    const srv = createServer(async (req, rsp) => {
      try {
        let archivo = join(dir, decodeURIComponent(new URL(req.url, "http://x").pathname));
        if (!archivo.startsWith(dir)) { rsp.writeHead(403); return rsp.end(); }
        if ((await stat(archivo).catch(() => null))?.isDirectory()) archivo = join(archivo, "index.html");
        const datos = await readFile(archivo);
        rsp.writeHead(200, { "Content-Type": MIME[extname(archivo)] ?? "application/octet-stream" });
        rsp.end(datos);
      } catch { rsp.writeHead(404); rsp.end("no encontrado"); }
    });
    srv.listen(0, "127.0.0.1", () => res(srv));
  });
}

function rutaNavegador() {
  if (process.env.CHROME_PATH) return process.env.CHROME_PATH;
  const mac = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
  if (existsSync(mac)) return mac;
  for (const n of ["google-chrome", "google-chrome-stable", "chromium", "chromium-browser"]) {
    const r = spawnSync("which", [n], { encoding: "utf8" });
    if (r.status === 0 && r.stdout.trim()) return r.stdout.trim();
  }
  return null;
}

async function lanzar(ruta) {
  const perfil = mkdtempSync(join(tmpdir(), "fim-chrome-"));
  const proc = spawn(ruta, ["--headless=new", "--remote-debugging-port=0", `--user-data-dir=${perfil}`,
    "--no-first-run", "--no-default-browser-check", "--disable-gpu", "--no-sandbox", "about:blank"],
  { stdio: ["ignore", "ignore", "pipe"] });
  const ws = await new Promise((res, rej) => {
    let buf = "";
    const t = setTimeout(() => rej(new Error("Chrome no respondió")), 20000);
    proc.stderr.on("data", (d) => {
      buf += d;
      const m = buf.match(/DevTools listening on (ws:\/\/\S+)/);
      if (m) { clearTimeout(t); res(m[1]); }
    });
  });
  return { proc, ws, perfil };
}

class CDP {
  constructor(url) { this.url = url; this.id = 0; this.pend = new Map(); this.oyentes = []; }
  abrir() {
    return new Promise((res, rej) => {
      this.sock = new WebSocket(this.url);
      this.sock.onopen = () => res();
      this.sock.onerror = (e) => rej(e);
      this.sock.onmessage = (ev) => {
        const m = JSON.parse(ev.data);
        if (m.id && this.pend.has(m.id)) {
          const { res: r, rej: j } = this.pend.get(m.id); this.pend.delete(m.id);
          m.error ? j(new Error(m.error.message)) : r(m.result);
        } else if (m.method) for (const f of this.oyentes) f(m);
      };
    });
  }
  enviar(method, params = {}, sessionId) {
    const id = ++this.id;
    this.sock.send(JSON.stringify({ id, method, params, sessionId }));
    return new Promise((res, rej) => this.pend.set(id, { res, rej }));
  }
}

const resultados = [];
const avisosGlobales = [];
function comprobar(nombre, ok, detalle = "") {
  resultados.push({ nombre, ok: Boolean(ok), detalle });
}

async function main() {
  if (!existsSync(join(SITIO, "pruebas", "componentes.html"))) {
    console.error(`No existe ${SITIO}/pruebas/componentes.html: ejecuta antes «quarto render --profile pruebas».`);
    return 1;
  }
  const ruta = rutaNavegador();
  if (!ruta) { console.error("No se ha encontrado Chrome/Chromium (define CHROME_PATH)."); return 1; }
  const srv = await servidor(SITIO);
  const origen = `http://127.0.0.1:${srv.address().port}`;
  const { proc, ws, perfil } = await lanzar(ruta);
  const cdp = new CDP(ws);
  try {
    await cdp.abrir();
    const { targetId } = await cdp.enviar("Target.createTarget", { url: "about:blank" });
    const { sessionId: s } = await cdp.enviar("Target.attachToTarget", { targetId, flatten: true });
    const errores = [];
    const peticiones = [];
    const avisosRed = [];
    cdp.oyentes.push((m) => {
      if (m.sessionId !== s) return;
      if (m.method === "Runtime.exceptionThrown") errores.push(m.params.exceptionDetails.text);
      if (m.method === "Runtime.consoleAPICalled" && m.params.type === "error") errores.push(JSON.stringify(m.params.args.map((a) => a.value)));
      if (m.method === "Log.entryAdded" && m.params.entry.level === "error") {
        // Un fallo de red al cargar del CDN admitido (ADR-013) es del entorno, no del
        // componente: se avisa aparte. Si OJS no carga, lo detectan sus comprobaciones.
        const e = m.params.entry;
        if (e.source === "network" && ADMITIDOS.some((r) => r.test(e.url || ""))) avisosRed.push(`${e.text} (${e.url})`);
        else errores.push(e.text);
      }
      if (m.method === "Network.requestWillBeSent") peticiones.push({ url: m.params.request.url, iniciador: JSON.stringify(m.params.initiator) });
    });
    for (const d of ["Runtime.enable", "Log.enable", "Network.enable", "Page.enable"]) await cdp.enviar(d, {}, s);
    const ev = async (expr) => {
      const r = await cdp.enviar("Runtime.evaluate", { expression: expr, awaitPromise: true, returnByValue: true }, s);
      if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description ?? r.exceptionDetails.text);
      return r.result.value;
    };
    const tecla = async (key, code = key, extra = {}) => {
      const base = { key, code, windowsVirtualKeyCode: { Enter: 13, Tab: 9, " ": 32 }[key] ?? 0, ...extra };
      await cdp.enviar("Input.dispatchKeyEvent", { type: "keyDown", ...base, text: key === "Enter" ? "\r" : key === " " ? " " : undefined }, s);
      await cdp.enviar("Input.dispatchKeyEvent", { type: "keyUp", ...base }, s);
      await dormir(60);
    };
    const escribir = async (texto) => {
      await ev(`(() => { const c = document.querySelector('#prueba-num input'); c.focus(); c.select(); return true; })()`);
      await cdp.enviar("Input.dispatchKeyEvent", { type: "keyDown", key: "Backspace", code: "Backspace", windowsVirtualKeyCode: 8 }, s);
      await cdp.enviar("Input.dispatchKeyEvent", { type: "keyUp", key: "Backspace", code: "Backspace", windowsVirtualKeyCode: 8 }, s);
      if (texto) await cdp.enviar("Input.insertText", { text: texto }, s);
      await tecla("Enter");
    };
    const estadoNum = () => ev(`(() => {
      const el = document.querySelector('#prueba-num');
      return { resultado: el.querySelector('.ej-resultado').textContent,
        diag: [...el.querySelectorAll('.ej-diagnostico.visible')].map((d) => d.dataset.caso),
        valor: el.querySelector('input').value,
        intentos: JSON.parse(localStorage.getItem('fim.ej.v1.prueba-num') || '{"intentos":0}').intentos };
    })()`);

    // ---- carga ----
    const cargada = new Promise((res) => cdp.oyentes.push((m) => { if (m.sessionId === s && m.method === "Page.loadEventFired") res(); }));
    await cdp.enviar("Page.navigate", { url: `${origen}/pruebas/componentes.html` }, s);
    await cargada;
    await dormir(800);
    await ev("localStorage.clear(); location.reload(); true");
    await dormir(1200);

    const montados = await ev("document.querySelectorAll('.ejercicio.ej-js').length");
    comprobar("todos los ejercicios se montan", montados === 6, String(montados));

    // ---- microevaluación: duración visible y predecir → experimentar ----
    comprobar("duración visible en la actividad", /≈ 2 min/.test(await ev("document.querySelector('#prueba-num .ej-duracion')?.textContent ?? ''")));
    const antes = await ev(`(() => { const o = document.getElementById('prueba-interactivo');
      return { bloq: o.classList.contains('fim-bloqueado'), inert: o.hasAttribute('inert'), aviso: !!document.querySelector('.fim-aviso-bloqueo') }; })()`);
    comprobar("el interactivo está bloqueado hasta predecir", antes.bloq && antes.inert && antes.aviso, JSON.stringify(antes));
    const despues = await ev(`(() => {
      const el = document.querySelector('#prueba-pred');
      el.querySelector('textarea').value = 'Se duplica';
      el.querySelector('textarea').dispatchEvent(new Event('input'));
      [...el.querySelectorAll('.ej-boton')].find((b) => b.textContent.startsWith('Fijar')).click();
      const o = document.getElementById('prueba-interactivo');
      return { bloq: o.classList.contains('fim-bloqueado'), inert: o.hasAttribute('inert'), aviso: !!document.querySelector('.fim-aviso-bloqueo') };
    })()`);
    comprobar("al fijar la predicción se desbloquea el interactivo", !despues.bloq && !despues.inert && !despues.aviso, JSON.stringify(despues));

    // ---- entradas no válidas: no gastan intentos ----
    await escribir("");
    let e = await estadoNum();
    comprobar("entrada vacía: mensaje y sin intento", /Escribe tu respuesta/.test(e.resultado) && e.intentos === 0, e.resultado);
    await escribir("doce");
    e = await estadoNum();
    comprobar("entrada no numérica: mensaje", /Escribe un número/.test(e.resultado) && e.intentos === 0, e.resultado);
    await escribir("12 kg");
    e = await estadoNum();
    comprobar("unidad desconocida: mensaje", /No reconozco/.test(e.resultado) && e.intentos === 0, e.resultado);
    await escribir("12,5 MPa");
    e = await estadoNum();
    comprobar("unidad incompatible: mensaje", /no es una unidad/.test(e.resultado) && e.intentos === 0, e.resultado);

    // ---- diagnóstico según el error (Enter real) ----
    for (const [valor, caso] of [["−12,5", "signo"], ["12500", "unidades"], ["25", "factor"], ["13,9", "otro"]]) {
      await escribir(valor);
      e = await estadoNum();
      comprobar(`diagnóstico «${caso}» para ${valor}`, e.diag.length === 1 && e.diag[0] === caso && /No es correcto/.test(e.resultado), JSON.stringify(e));
    }
    // ---- límite de tolerancia y acierto con otra unidad ----
    await escribir("12 626 N");  // 1 % de 12,5 kN = 0,125 kN → 12,625 kN está justo fuera del borde
    e = await estadoNum();
    comprobar("fuera de tolerancia por poco: incorrecto", /No es correcto/.test(e.resultado), e.resultado);
    await escribir("12 500 N");
    e = await estadoNum();
    comprobar("acierto con unidad equivalente y sin recuento de intentos", /Correcto/.test(e.resultado) && !/intentos/.test(e.resultado) && e.diag.length === 0, e.resultado);

    // ---- reinicio con teclado ----
    await ev("[...document.querySelectorAll('#prueba-num .ej-boton')].find((b) => b.textContent === 'Reiniciar').focus(); true");
    await tecla("Enter");
    e = await estadoNum();
    comprobar("reiniciar con teclado limpia el ejercicio", e.resultado === "" && e.valor === "" && e.diag.length === 0 && e.intentos === 0, JSON.stringify(e));

    // ---- Tab y foco visible ----
    await ev("document.querySelector('#prueba-num input').focus(); true");
    await tecla("Tab");
    const foco = await ev(`(() => { const a = document.activeElement; const st = getComputedStyle(a);
      return { texto: a.textContent, visible: a.matches(':focus-visible'), contorno: st.outlineStyle !== 'none' && parseFloat(st.outlineWidth) > 0 }; })()`);
    comprobar("Tab lleva del campo al botón Comprobar con foco visible", foco.texto === "Comprobar" && foco.visible && foco.contorno, JSON.stringify(foco));

    // ---- opción múltiple y verdadero/falso razonado ----
    const opcion = await ev(`(() => {
      const el = document.querySelector('#prueba-q01');
      el.querySelectorAll('input')[1].click();
      [...el.querySelectorAll('.ej-boton')].find((b) => b.textContent === 'Comprobar').click();
      const op = el.querySelectorAll('.ej-opcion')[1];
      return { marca: op.querySelector('.ej-marca').textContent, fb: op.querySelector('.ej-feedback').classList.contains('visible') };
    })()`);
    comprobar("opción incorrecta: marca de texto y retroalimentación específica", /Incorrecta/.test(opcion.marca) && opcion.fb, JSON.stringify(opcion));
    const vf = await ev(`(() => {
      const el = document.querySelector('#prueba-q03');
      el.querySelectorAll('input')[1].click();
      [...el.querySelectorAll('.ej-boton')].find((b) => b.textContent === 'Comprobar').click();
      return el.querySelector('.ej-resultado').textContent;
    })()`);
    comprobar("V/F razonado exige justificación", /justificación/.test(vf), vf);

    // ---- accesibilidad ----
    const acc = await ev(`(() => {
      const sinEtiqueta = [...document.querySelectorAll('.ejercicio input[type=text], .ejercicio textarea')]
        .filter((c) => !c.getAttribute('aria-label') && !c.closest('label')).length;
      const radiosSinLabel = [...document.querySelectorAll('.ejercicio input[type=radio], .ejercicio input[type=checkbox]')]
        .filter((c) => !c.closest('label')).length;
      const botonesSinTexto = [...document.querySelectorAll('.ejercicio button')].filter((b) => !b.textContent.trim()).length;
      const vivas = [...document.querySelectorAll('.ej-resultado')].every((r) => r.getAttribute('role') === 'status' && r.getAttribute('aria-live') === 'polite');
      return { sinEtiqueta, radiosSinLabel, botonesSinTexto, vivas };
    })()`);
    comprobar("etiquetas accesibles y regiones vivas", acc.sinEtiqueta === 0 && acc.radiosSinLabel === 0 && acc.botonesSinTexto === 0 && acc.vivas, JSON.stringify(acc));

    // ---- fotos: alternativa textual sin imagen ----
    const foto = await ev(`({ alt: document.querySelectorAll('.fim-foto-alternativa').length,
      img: document.querySelectorAll('img[src*="fotos-privadas"]').length })`);
    comprobar("foto: alternativa textual y ninguna imagen privada", foto.alt === 1 && foto.img === 0, JSON.stringify(foto));

    // ---- figuras (ADR-014): accesibilidad, símbolos, vistas, escala y tema ----
    const fig = await ev(`(() => {
      const figs = [...document.querySelectorAll('svg.fim-fig')];
      const accesibles = figs.every((f) => f.getAttribute('role') === 'img' && (f.getAttribute('aria-labelledby') || '')
        .split(/\\s+/).filter(Boolean).length === 2 && f.getAttribute('aria-labelledby').split(/\\s+/)
        .every((id) => (document.getElementById(id)?.textContent || '').trim().length > 0));
      const refs = [...document.querySelectorAll('svg.fim-fig use')].map((u) => u.getAttribute('href'));
      const rotas = refs.filter((h) => !document.getElementById(h.slice(1)));
      return { n: figs.length, accesibles, biblioteca: document.querySelectorAll('svg.fim-fig-simbolos').length,
        usos: refs.length, rotas };
    })()`);
    comprobar("figuras accesibles (role, título y descripción) y símbolos resueltos",
      fig.n === 5 && fig.accesibles && fig.biblioteca === 1 && fig.usos > 10 && fig.rotas.length === 0, JSON.stringify(fig));

    const vistas = () => ev(`(() => {
      const s = document.getElementById('prueba-voladizo');
      const tec = s.querySelector('.fim-fig-tecnica'), con = s.querySelector('.fim-fig-solo-conceptual');
      return { vista: s.getAttribute('data-vista'),
        pulsados: [...document.querySelectorAll('#fig-prueba-voladizo .fim-fig-vista')].map((b) => b.getAttribute('aria-pressed')),
        tecnica: getComputedStyle(tec).display !== 'none', conceptual: getComputedStyle(con).display !== 'none' };
    })()`);
    const v0 = await vistas();
    comprobar("figura con niveles: arranca en la vista conceptual", v0.vista === "conceptual" && !v0.tecnica && v0.conceptual
      && v0.pulsados.join() === "true,false", JSON.stringify(v0));
    await ev("document.querySelectorAll('#fig-prueba-voladizo .fim-fig-vista')[0].focus(); true");
    await tecla("Tab");
    const focoVista = await ev(`(() => { const a = document.activeElement; const st = getComputedStyle(a);
      return { texto: a.textContent, contorno: st.outlineStyle !== 'none' && parseFloat(st.outlineWidth) > 0 }; })()`);
    await tecla(" ");
    const v1 = await vistas();
    comprobar("teclado: Tab y Espacio pasan a la vista técnica con foco visible", focoVista.texto === "Técnica"
      && focoVista.contorno && v1.vista === "tecnica" && v1.tecnica && !v1.conceptual && v1.pulsados.join() === "false,true",
      JSON.stringify({ focoVista, v1 }));

    // Escala a 375 px: ningún rótulo por debajo del texto secundario (0,82 rem) ni desbordamiento.
    await cdp.enviar("Emulation.setDeviceMetricsOverride", { width: 375, height: 812, deviceScaleFactor: 2, mobile: true }, s);
    await ev("location.reload(); true");
    await dormir(1500);
    await ev("document.querySelectorAll('#fig-prueba-voladizo .fim-fig-vista')[1]?.click(); true");
    const escala = await ev(`(() => {
      const min = 0.82 * parseFloat(getComputedStyle(document.documentElement).fontSize);
      const px = [...document.querySelectorAll('svg.fim-fig:not(.fim-fig-tikz) :is(text, tspan)')]
        .filter((x) => x.getBoundingClientRect().height > 0).map((x) => { const sv = x.closest('svg');
          return parseFloat(getComputedStyle(x).fontSize) * sv.getBoundingClientRect().width / sv.viewBox.baseVal.width; });
      const tk = document.querySelector('svg.fim-fig-tikz');
      const tikz = 12 * tk.getBoundingClientRect().width / tk.viewBox.baseVal.width;
      return { min: +min.toFixed(2), rotulo: +Math.min(...px).toFixed(2), tikz: +tikz.toFixed(2),
        // Con emulación móvil, si algo desborda el navegador ensancha la ventana
        // (innerWidth > 375): se exige innerWidth = 375 y scrollWidth ≤ clientWidth.
        desborde: Math.max(document.documentElement.scrollWidth - document.documentElement.clientWidth,
          innerWidth - 375) };
    })()`);
    comprobar("375 px: rótulos ≥ texto secundario y sin desbordamiento horizontal",
      escala.rotulo >= escala.min && escala.tikz >= escala.min && escala.desborde <= 0, JSON.stringify(escala));

    // Tema oscuro: las figuras toman los tokens del tema (también la de TikZ).
    await cdp.enviar("Emulation.setEmulatedMedia", { features: [{ name: "prefers-color-scheme", value: "dark" }] }, s);
    await ev("location.reload(); true");
    await dormir(1500);
    const tema = await ev(`(() => {
      const carga = getComputedStyle(document.querySelector('#prueba-voladizo text.fim-fig-carga')).fill;
      const tk = [...document.querySelectorAll('svg.fim-fig-tikz [style*="--fim-fig-esfuerzo"]')][0];
      return { oscuro: document.body.classList.contains('quarto-dark'), carga, tikz: getComputedStyle(tk).fill };
    })()`);
    comprobar("tema oscuro: figuras SVG y TikZ con los tokens oscuros", tema.oscuro && tema.carga === "rgb(255, 155, 122)"
      && tema.tikz === "rgb(185, 164, 245)", JSON.stringify(tema));
    await cdp.enviar("Emulation.setEmulatedMedia", { features: [{ name: "prefers-color-scheme", value: "light" }] }, s);
    await cdp.enviar("Emulation.clearDeviceMetricsOverride", {}, s);

    // ---- recursos: los componentes locales no piden nada fuera ----
    const propias = peticiones.filter((p) => /\/assets\/js\//.test(p.url) || /\/assets\/js\//.test(p.iniciador));
    const externasPropias = propias.filter((p) => !p.url.startsWith(origen) && !p.url.startsWith("data:"));
    comprobar("los módulos de assets/js se sirven en local y no piden recursos externos",
      propias.some((p) => p.url.endsWith("/assets/js/ejercicios.js")) && externasPropias.length === 0,
      JSON.stringify(externasPropias.map((p) => p.url)));

    // ---- roseta de E01 (Entrega 2): datos de f01.json, predicción, teclado ----
    if (existsSync(join(SITIO, "pruebas", "roseta-e01.html"))) {
      const f01 = JSON.parse(readFileSync(join(RAIZ, "data", "referencia", "f01.json"), "utf8"));
      const valores = Object.fromEntries(Object.entries(f01.e01).filter(([, v]) => typeof v === "number").map(([k, v]) => [`e01.${k}`, v]));
      const est = estadoDesdeValores(valores);
      const esperado = (psi) => lecturas(est, psi).map((e) => textoMicro(e).replace("\u00a0με", ""));
      await cdp.enviar("Page.navigate", { url: `${origen}/pruebas/roseta-e01.html` }, s);
      await dormir(1500);
      await ev("localStorage.clear(); location.reload(); true");
      await dormir(1500);
      const leer = () => ev(`(() => { const s = document.getElementById('roseta-e01');
        return { lect: ['a', 'b', 'c'].map((n) => s.querySelector('[data-roseta="lectura-' + n + '"]').textContent),
          psi: s.getAttribute('data-psi'), bloqueado: document.getElementById('roseta-interactivo').inert,
          principal: s.querySelector('[data-roseta="principal"]').getAttribute('visibility'),
          giro: s.querySelector('[data-roseta="giro"]').getAttribute('transform'),
          estado: document.querySelector('.fim-roseta-estado').textContent }; })()`);
      const r0 = await leer();
      comprobar("roseta: lecturas de f01.json en ψ = 0 e interactivo bloqueado hasta predecir",
        r0.lect.join() === esperado(0).join() && r0.psi === "0" && r0.bloqueado === true, JSON.stringify({ r0, esperado: esperado(0) }));
      await ev(`(() => { const p = document.getElementById('roseta-pred'); p.querySelectorAll('input')[1].click();
        [...p.querySelectorAll('button')].find((b) => /Fijar/.test(b.textContent)).click(); return true; })()`);
      await ev("document.getElementById('roseta-e01-psi').focus(); true");
      const objetivo = Math.round(f01.e01.theta_p_deg);
      for (let i = 0; i < objetivo; i++) await tecla("ArrowRight", "ArrowRight", { windowsVirtualKeyCode: 39 });
      await ev("document.querySelector('.fim-roseta-principal').focus(); true");
      await tecla(" ");
      const r1 = await leer();
      const giroP = (-principalesPlano(est).thetaP).toFixed(2).replace(/\.?0+$/, "");
      comprobar("roseta: con el teclado, ψ = θp redondeado da las lecturas del núcleo y la galga a en su máximo",
        r1.bloqueado === false && r1.psi === String(objetivo) && r1.lect.join() === esperado(objetivo).join()
        && r1.giro === `rotate(${-objetivo} 200 165)` && /εa \+ εc = 300/.test(r1.estado),
        JSON.stringify({ r1, esperado: esperado(objetivo) }));
      const principal = await ev(`document.querySelector('#roseta-e01 [data-roseta="principal"]').getAttribute('transform')`);
      comprobar("roseta: la casilla muestra la dirección principal en θp de f01.json", r1.principal === "visible"
        && principal === `rotate(${giroP} 200 165)`, JSON.stringify({ principal, giroP }));
    }

    // ---- portada del libro ----
    await cdp.enviar("Page.navigate", { url: `${origen}/index.html` }, s);
    await dormir(1200);

    // ---- Observable JS con execute.enabled: false (ADR-002, ADR-013) ----
    await cdp.enviar("Page.navigate", { url: `${origen}/pruebas/ojs-minima.html` }, s);
    let ojs = { texto: false, svg: 0 };
    for (let i = 0; i < 40 && !(ojs.texto && ojs.svg); i++) {
      await dormir(250);
      ojs = await ev(`({ texto: /Doble:\\s*80/.test(document.body.innerText),
        svg: document.querySelectorAll('.cell-output-display svg, .observablehq svg').length })`);
    }
    comprobar("OJS reactivo: el valor derivado y el gráfico de Plot aparecen", ojs.texto && ojs.svg > 0, JSON.stringify(ojs));
    comprobar("consola sin errores (componentes, portada y OJS)", errores.length === 0, errores.join(" | "));

    // ---- recursos externos: solo los admitidos por ADR-013 ----
    const admitidos = ADMITIDOS;
    const externas = [...new Set(peticiones.map((p) => p.url))]
      .filter((u) => /^https?:/.test(u) && !u.startsWith(origen));
    const noAdmitidas = externas.filter((u) => !admitidos.some((r) => r.test(u)));
    comprobar("recursos externos solo del runtime de Quarto (ADR-013); ninguna fuente remota",
      noAdmitidas.length === 0, JSON.stringify(noAdmitidas));

    // ---- páginas del libro publicado con interactivos (comprobaciones genéricas) ----
    await revisarPaginasDelLibro({ cdp, s, ev, errores, peticiones });
    avisosGlobales.push(...avisosRed);
  } finally {
    try { cdp.sock?.close(); } catch { /* nada */ }
    proc.kill("SIGKILL");
    srv.close();
    await dormir(200);
    try { rmSync(perfil, { recursive: true, force: true }); } catch { /* nada */ }
  }

  for (const r of resultados) console.log(`${r.ok ? "✔" : "✘"} ${r.nombre}${r.ok ? "" : ` — ${r.detalle}`}`);
  for (const a of avisosGlobales) console.log(`AVISO (red, ADR-013): ${a}`);
  const fallos = resultados.filter((r) => !r.ok).length;
  console.log(`\nNavegador: ${resultados.length - fallos}/${resultados.length} comprobaciones superadas.`);
  return fallos ? 1 : 0;
}

/**
 * Recorre las páginas de _book/ que tienen OJS, ejercicios, figuras con niveles o
 * interactivos (la lista sale del propio libro: no hay que mantenerla) y aplica
 * comprobaciones genéricas, sin guion por capítulo:
 *   consola sin errores · recursos externos solo de ADR-013 · ninguna celda OJS
 *   en error · ejercicios montados · selector de niveles · interactivos montados
 *   (data-fim-<nombre>-montada) · destinos de «desbloquea» inertes hasta predecir.
 * Y, a 375 px con emulación móvil: innerWidth = 375 y scrollWidth ≤ clientWidth
 * (sin desbordamiento horizontal), con los elementos culpables si falla, y sin
 * errores de consola en esa carga (p. ej., atributos SVG mal formados).
 */
async function revisarPaginasDelLibro({ cdp, s, ev, errores, peticiones }) {
  const paginas = paginasInteractivas(LIBRO);
  if (paginas.length === 0) {
    console.log(`(Sin páginas interactivas en ${LIBRO}: ejecuta «quarto render» para revisarlas.)`);
    return;
  }
  const srv = await servidor(LIBRO);
  const origen = `http://127.0.0.1:${srv.address().port}`;
  try {
    for (const pagina of paginas) {
      const e0 = errores.length;
      const p0 = peticiones.length;
      await cdp.enviar("Page.navigate", { url: `${origen}/${pagina}` }, s);
      await dormir(600);
      await ev("try { localStorage.clear(); } catch {} location.reload(); true");
      // Espera a que OJS termine: sin celdas en ejecución durante 3 sondeos seguidos (máx. ~10 s).
      let estables = 0;
      for (let i = 0; i < 40 && estables < 3; i++) {
        await dormir(250);
        const ocupado = await ev(`document.readyState !== "complete" ||
          document.querySelectorAll('.observablehq--running, .observablehq--pending').length > 0`);
        estables = ocupado ? 0 : estables + 1;
      }
      const r = await ev(`(() => {
        const ejercicios = [...document.querySelectorAll('.ejercicio')];
        const niveles = [...document.querySelectorAll('svg.fim-fig[data-niveles]')];
        const interactivos = [...document.querySelectorAll('[data-fim-interactivo]')];
        const bloqueos = [...document.querySelectorAll('.ejercicio[data-desbloquea]')]
          .map((e) => document.getElementById(e.getAttribute('data-desbloquea')));
        return {
          ojsError: document.querySelectorAll('.observablehq--error').length,
          ejercicios: ejercicios.length,
          sinMontar: ejercicios.filter((e) => !e.classList.contains('ej-js')).map((e) => e.id),
          niveles: niveles.length,
          sinVista: niveles.filter((f) => !f.getAttribute('data-vista')).map((f) => f.id),
          interactivos: interactivos.length,
          sinInteractivo: interactivos.filter((f) => f.getAttribute('data-fim-' + f.getAttribute('data-fim-interactivo') + '-montada') !== '1')
            .map((f) => f.id || f.getAttribute('data-fim-interactivo')),
          bloqueos: bloqueos.length,
          sinBloquear: bloqueos.filter((b) => !b || !b.inert).length,
        };
      })()`);
      const nuevosErrores = errores.slice(e0);
      const externas = [...new Set(peticiones.slice(p0).map((p) => p.url))]
        .filter((u) => /^https?:/.test(u) && !u.startsWith(origen) && !ADMITIDOS.some((a) => a.test(u)));
      const ok = nuevosErrores.length === 0 && externas.length === 0 && r.ojsError === 0 && r.sinMontar.length === 0
        && r.sinVista.length === 0 && r.sinInteractivo.length === 0 && r.sinBloquear === 0;
      const resumen = [`${r.ejercicios} ejercicios`, `${r.niveles} figuras con niveles`, `${r.interactivos} interactivos`,
        `${r.bloqueos} predicciones con bloqueo`].join(", ");
      comprobar(`libro · ${pagina}: ${resumen}`, ok,
        JSON.stringify({ errores: nuevosErrores, externas, ojsError: r.ojsError, sinMontar: r.sinMontar,
          sinVista: r.sinVista, sinInteractivo: r.sinInteractivo, sinBloquear: r.sinBloquear }));

      // A 375 px: sin desbordamiento horizontal.
      const e1 = errores.length;
      await cdp.enviar("Emulation.setDeviceMetricsOverride", { width: 375, height: 812, deviceScaleFactor: 2, mobile: true }, s);
      try {
        await cdp.enviar("Page.navigate", { url: `${origen}/${pagina}` }, s);
        await dormir(600);
        for (let i = 0, estables = 0; i < 40 && estables < 3; i++) {
          await dormir(250);
          const ocupado = await ev(`document.readyState !== "complete" ||
            document.querySelectorAll('.observablehq--running, .observablehq--pending').length > 0`);
          estables = ocupado ? 0 : estables + 1;
        }
        const m = await ev(MEDIR_DESBORDE);
        const erroresMovil = errores.slice(e1);
        comprobar(`libro · ${pagina} a 375 px: sin desbordamiento horizontal`,
          m.inner === 375 && m.scroll <= m.client && erroresMovil.length === 0,
          JSON.stringify({ ...m, errores: erroresMovil }));
      } finally {
        await cdp.enviar("Emulation.clearDeviceMetricsOverride", {}, s);
      }
    }
  } finally {
    srv.close();
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  main().then((c) => process.exit(c), (e) => { console.error(e); process.exit(1); });
}
