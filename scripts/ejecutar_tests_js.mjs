// Ejecuta con node:test todos los *.test.js de assets/js/ sin depender de la
// expansión de comodines de la shell (funciona igual en zsh, bash, sh y CI).
// Código original de FIM (MIT).
import { readdirSync, statSync } from "node:fs";
import { join, relative } from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const raiz = fileURLToPath(new URL("..", import.meta.url));

function buscar(dir, salida = []) {
  for (const nombre of readdirSync(dir).sort()) {
    const ruta = join(dir, nombre);
    if (statSync(ruta).isDirectory()) buscar(ruta, salida);
    else if (nombre.endsWith(".test.js")) salida.push(ruta);
  }
  return salida;
}

const archivos = buscar(join(raiz, "assets", "js"));
if (archivos.length === 0) {
  console.error("No se ha encontrado ningún *.test.js en assets/js/.");
  process.exit(1);
}
console.log(`Pruebas JS (${archivos.length} ficheros): ${archivos.map((a) => relative(raiz, a)).join(", ")}`);
const r = spawnSync(process.execPath, ["--test", ...archivos], { stdio: "inherit", cwd: raiz });
process.exit(r.status ?? 1);
