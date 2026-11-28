#!/usr/bin/env python3
"""Compila las figuras TikZ de assets/figures/tikz/*.tex a SVG tematizado.

  python3 scripts/compilar_tikz.py              compila las que hayan cambiado
  python3 scripts/compilar_tikz.py --forzar     recompila todas
  python3 scripts/compilar_tikz.py NOMBRE ...   solo esas
  python3 scripts/compilar_tikz.py --vista DIR  además deja un PNG de cada figura en DIR
  python3 scripts/compilar_tikz.py --comprobar  no compila; falla si algún SVG no
                                                corresponde a sus fuentes o incumple
                                                el contrato (para la CI, sin LaTeX)

Adaptado de resistencia@3b2d487, scripts/compilar_tikz.py (MIT, © 2026 Rafael
Castro Triguero). Cambios en FIM (ADR-014):

* rutas de FIM: fuentes, estilo común ``fim.sty`` y SVG en assets/figures/tikz/;
* **SVG tematizado**: pdftocairo no dibuja fondo (transparente); después cada
  color de la paleta de ``fim.sty`` se sustituye por ``var(--fim-fig-…, #claro)``,
  de modo que la figura, insertada en línea con ``{{< tikz … >}}``, sigue el tema
  claro u oscuro de la página. Un color fuera de la paleta hace fallar la
  compilación (la transparencia se pide con ``opacity``, no mezclando colores);
* ids con prefijo ``fimtk-<nombre>-`` (varias figuras en la misma página),
  ``href`` en lugar de ``xlink:href`` y sin ``width``/``height`` fijos;
* datos desde ``data/referencia/*.json`` (ADR-002) con ``\\fimdato{f01.e01.clave}``,
  en lugar de macros escritas a mano; el JSON citado entra en el sello;
* legibilidad a 375 px: clase ``standalone`` a 12 pt, sin tamaños menores que
  ``\\normalsize`` y ancho natural ≤ 277 pt (texto ≥ 14 px en la columna de 324 px
  que queda a 375 px).

Cada figura lleva un sello SHA-256 (assets/figures/tikz/sellos.json) de su .tex,
del estilo fim.sty, de las tablas ``datos/*.dat`` y de **los valores que cita**
con ``\\fimdato`` (clave = valor), no del JSON entero: regenerar el JSON sin
cambiar esos números (por ejemplo, solo ``metadatos.huellas``) no desfasa el
SVG; cambiar un valor citado, sí.
Requiere pdflatex y pdftocairo (poppler); el texto queda convertido a trazos.
Solo biblioteca estándar de Python.
"""
from __future__ import annotations

import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
TIKZ = "assets/figures/tikz"          # fuentes .tex, estilo, SVG generados y sellos
ESTILO = "fim.sty"
DATOS = "assets/figures/tikz/datos"   # tablas que genera Julia (FIM.jl)
REFERENCIA = "data/referencia"        # JSON de referencia (ADR-002)
VERSION_SCRIPT = "fim-2"              # súbela si cambia la forma de compilar, tematizar o sellar

ANCHO_MAX_PT = 277.0                  # 12 pt · 324 px (columna a 375 px) / 14 px
TAMANOS_PROHIBIDOS = ("tiny", "scriptsize", "footnotesize", "small")
CABECERA = "<!-- Generado por scripts/compilar_tikz.py desde {nombre}.tex (ADR-014). No editar a mano. -->\n"


# ---------------------------------------------------------------- fuentes y sellos

def datos_de(tex: Path, raiz: Path) -> list[Path]:
    """Tablas de datos (datos/NOMBRE.dat) que cita la figura, en orden alfabético."""
    nombres = sorted(set(re.findall(r"datos/([\w.\-]+\.(?:dat|txt))", tex.read_text(encoding="utf-8"))))
    return [raiz / DATOS / n for n in nombres]


def claves_fimdato(tex: Path) -> list[str]:
    """Claves «archivo.ruta» citadas con \\fimdato{…} (sin contar los comentarios)."""
    texto = re.sub(r"(?<!\\)%.*", "", tex.read_text(encoding="utf-8"))
    return sorted(set(re.findall(r"\\fimdato\{([\w\-]+\.[\w.\-]+)\}", texto)))


def json_de(tex: Path, raiz: Path) -> list[Path]:
    """JSON de referencia que cita la figura con \\fimdato{archivo.ruta}."""
    nombres = sorted({c.split(".", 1)[0] for c in claves_fimdato(tex)})
    return [raiz / REFERENCIA / f"{n}.json" for n in nombres]


def valor_citado(raiz: Path, clave: str) -> float:
    """Número de data/referencia para «archivo.ruta» (listas desde 1)."""
    archivo, ruta = clave.split(".", 1)
    actual = json.loads((raiz / REFERENCIA / f"{archivo}.json").read_text(encoding="utf-8"))
    for parte in ruta.split("."):
        if isinstance(actual, list) and parte.isdigit() and 1 <= int(parte) <= len(actual):
            actual = actual[int(parte) - 1]
        elif isinstance(actual, dict) and parte in actual:
            actual = actual[parte]
        else:
            raise KeyError(f"\\fimdato{{{clave}}}: no existe en {archivo}.json")
    if isinstance(actual, bool) or not isinstance(actual, (int, float)):
        raise KeyError(f"\\fimdato{{{clave}}}: no es un número")
    return float(actual)


def entradas(tex: Path, raiz: Path) -> list[Path]:
    """Archivos de los que depende el SVG de ``tex`` (los JSON, solo por sus valores citados)."""
    return [tex, raiz / TIKZ / ESTILO, *datos_de(tex, raiz)]


def sello(tex: Path, raiz: Path) -> str:
    h = hashlib.sha256(VERSION_SCRIPT.encode())
    for p in entradas(tex, raiz):
        h.update(p.name.encode())
        h.update(p.read_bytes())
    for clave in claves_fimdato(tex):
        h.update(f"{clave}={valor_citado(raiz, clave)!r}\n".encode())
    return h.hexdigest()


def leer_sellos(raiz: Path) -> dict:
    ruta = raiz / TIKZ / "sellos.json"
    return json.loads(ruta.read_text(encoding="utf-8")) if ruta.exists() else {}


def guardar_sellos(raiz: Path, datos: dict) -> None:
    (raiz / TIKZ).mkdir(parents=True, exist_ok=True)
    (raiz / TIKZ / "sellos.json").write_text(
        json.dumps(datos, indent=2, sort_keys=True, ensure_ascii=False) + "\n", encoding="utf-8")


def figuras(raiz: Path) -> list[Path]:
    return sorted((raiz / TIKZ).glob("*.tex"))


# ---------------------------------------------------------------- paleta y tematización

def paleta(raiz: Path) -> dict[str, str]:
    """Color HTML (mayúsculas) → token CSS, leído de fim.sty.

    ``\\definecolor{fimcarga}{HTML}{B0361A}`` → ``{"B0361A": "--fim-fig-carga"}``.
    El negro (texto por defecto de LaTeX) se trata como ``--fim-fig-texto``.
    """
    texto = (raiz / TIKZ / ESTILO).read_text(encoding="utf-8")
    pares = re.findall(r"\\definecolor\{fim([a-z]+)\}\{HTML\}\{([0-9A-Fa-f]{6})\}", texto)
    if not pares:
        raise ValueError(f"{TIKZ}/{ESTILO} no define colores fim…")
    tabla: dict[str, str] = {}
    for nombre, hexa in pares:
        hexa = hexa.upper()
        if hexa in tabla:
            raise ValueError(f"{ESTILO}: el color {hexa} está repetido ({tabla[hexa]} y fim{nombre})")
        tabla[hexa] = f"--fim-fig-{nombre}"
    tabla.setdefault("000000", "--fim-fig-texto")
    return tabla


def _hex_de_rgb(texto: str) -> str:
    """``rgb(5.88%, 13.33%, 20%)`` o ``rgb(15, 34, 51)`` → ``0F2233``."""
    partes = [p.strip() for p in texto.split(",")]
    if len(partes) != 3:
        raise ValueError(f"color no reconocido: rgb({texto})")
    valores = []
    for p in partes:
        v = float(p[:-1]) * 255 / 100 if p.endswith("%") else float(p)
        valores.append(max(0, min(255, round(v))))
    return "".join(f"{v:02X}" for v in valores)


def _token(hexa: str, tabla: dict[str, str], nombre: str) -> str:
    if hexa in tabla:
        return tabla[hexa]
    # pdftocairo redondea: admite ±1 en cada canal.
    for h, t in tabla.items():
        if all(abs(int(h[i:i + 2], 16) - int(hexa[i:i + 2], 16)) <= 1 for i in (0, 2, 4)):
            return t
    raise ValueError(f"{nombre}: color #{hexa} fuera de la paleta de {ESTILO}; usa los colores fim… "
                     "(y opacity para aclarar, no mezclas como fimcarga!30)")


def tematizar(svg: str, nombre: str, tabla: dict[str, str]) -> str:
    """Convierte la salida de pdftocairo en un SVG apto para insertar en línea."""
    svg = re.sub(r"^\s*<\?xml[^>]*\?>\s*", "", svg)

    # Raíz: sin tamaño fijo ni xlink; conserva el viewBox.
    m = re.search(r"<svg\b[^>]*>", svg)
    if not m:
        raise ValueError(f"{nombre}: la salida de pdftocairo no contiene <svg>")
    raiz = m.group(0)
    raiz = re.sub(r'\s(?:width|height|xmlns:xlink|version)="[^"]*"', "", raiz)
    svg = svg[:m.start()] + raiz + svg[m.end():]

    # Fondo: pdftocairo no lo dibuja; si una versión futura añade un rectángulo de
    # página blanco y opaco como primer elemento, se elimina.
    svg = re.sub(r'(<svg\b[^>]*>\s*)<rect x="0" y="0" width="[^"]*" height="[^"]*" fill="rgb\(100%,\s*100%,\s*100%\)"[^>]*/>',
                 r"\1", svg, count=1)

    # Colores → tokens, como estilo en línea (admite var(); un atributo no siempre).
    def declaracion(prop: str, valor: str) -> str:
        token = _token(_hex_de_rgb(valor), tabla, nombre)
        claro = next(h for h, t in tabla.items() if t == token)
        return f"{prop}:var({token},#{claro})"

    def etiqueta(m_tag: re.Match) -> str:
        t = m_tag.group(0)
        estilos: list[str] = []

        def recoger(m_attr: re.Match) -> str:
            estilos.append(declaracion(m_attr.group(1), m_attr.group(2)))
            return ""
        t = re.sub(r'\s(fill|stroke)="rgb\(([^)]*)\)"', recoger, t)
        if re.search(r'(fill|stroke)="#', t):
            raise ValueError(f"{nombre}: color hexadecimal inesperado en {t[:80]}")
        if not estilos:
            return t
        if re.search(r'\sstyle="', t):
            return re.sub(r'\sstyle="([^"]*)"', lambda s: f' style="{s.group(1).rstrip(";")};{";".join(estilos)}"', t, count=1)
        cierre = "/>" if t.endswith("/>") else ">"
        return t[: -len(cierre)].rstrip() + f' style="{";".join(estilos)}"' + cierre

    svg = re.sub(r"<[a-zA-Z][^<>]*>", etiqueta, svg)

    # Ids con prefijo propio y referencias coherentes.
    prefijo = f"fimtk-{nombre}-"
    svg = re.sub(r'\sid="([^"]+)"', lambda m_id: f' id="{prefijo}{m_id.group(1)}"', svg)
    svg = re.sub(r'\s(?:xlink:)?href="#([^"]+)"', lambda m_h: f' href="#{prefijo}{m_h.group(1)}"', svg)
    svg = re.sub(r"url\(#([^)]+)\)", lambda m_u: f"url(#{prefijo}{m_u.group(1)})", svg)
    return CABECERA.format(nombre=nombre) + svg.strip() + "\n"


def ancho_pt(svg: str) -> float:
    m = re.search(r'<svg\b[^>]*\sviewBox="([-\d.\s]+)"', svg)
    if not m:
        raise ValueError("SVG sin viewBox")
    return float(m.group(1).split()[2])


# ---------------------------------------------------------------- contrato de las fuentes

def revisar_fuente(tex: Path) -> list[str]:
    """Reglas de legibilidad de la fuente .tex (no necesitan LaTeX)."""
    texto = tex.read_text(encoding="utf-8")
    sin_comentarios = re.sub(r"(?<!\\)%.*", "", texto)
    errores = []
    clase = re.search(r"\\documentclass(\[[^\]]*\])?\{standalone\}", sin_comentarios)
    if not clase or "12pt" not in (clase.group(1) or ""):
        errores.append(f"{tex.name}: usa \\documentclass[12pt,…]{{standalone}} (rótulos legibles a 375 px)")
    if not re.search(r"\\usepackage\{fim\}", sin_comentarios):
        errores.append(f"{tex.name}: falta \\usepackage{{fim}} (paleta y estilos comunes)")
    for t in TAMANOS_PROHIBIDOS:
        if re.search(rf"\\{t}\b", sin_comentarios):
            errores.append(f"{tex.name}: \\{t} hace el texto ilegible en móvil; usa \\normalsize o mayor")
    if re.search(r"\b(?:white|black|red|blue|green|gray|cyan|magenta|yellow|orange)\b(?:!\d+)?", sin_comentarios):
        errores.append(f"{tex.name}: usa solo los colores fim… de fim.sty (el tema oscuro no puede adaptarlos)")
    if re.search(r"\bfim[a-z]+!\d", sin_comentarios):
        errores.append(f"{tex.name}: no mezcles colores (fim…!30); aclara con opacity")
    return errores


def revisar_svg(svg: str, nombre: str) -> list[str]:
    """Invariantes del SVG tematizado."""
    errores = []
    if "rgb(" in svg:
        errores.append(f"{nombre}: el SVG conserva colores rgb() sin tematizar")
    raiz = re.search(r"<svg\b[^>]*>", svg)
    if raiz and re.search(r'\s(?:width|height)="', raiz.group(0)):
        errores.append(f"{nombre}: el <svg> no debe llevar width/height")
    try:
        ancho = ancho_pt(svg)
        if ancho > ANCHO_MAX_PT:
            errores.append(f"{nombre}: ancho natural {ancho:.0f} pt > {ANCHO_MAX_PT:.0f} pt; "
                           "los rótulos bajarían de 14 px a 375 px (reduce la figura o divídela)")
    except ValueError as e:
        errores.append(f"{nombre}: {e}")
    if re.search(r'\sid="(?!fimtk-' + re.escape(nombre) + r'-)', svg):
        errores.append(f"{nombre}: hay ids sin el prefijo fimtk-{nombre}-")
    return errores


def comprobar(raiz: Path = RAIZ) -> list[str]:
    errores = []
    sellos = leer_sellos(raiz)
    for tex in figuras(raiz):
        nombre = tex.stem
        errores.extend(revisar_fuente(tex))
        svg = raiz / TIKZ / f"{nombre}.svg"
        if not svg.exists():
            errores.append(f"{nombre}: falta {TIKZ}/{nombre}.svg (compila con scripts/compilar_tikz.py)")
            continue
        faltan = [str(p.relative_to(raiz)) for p in [*entradas(tex, raiz), *json_de(tex, raiz)] if not p.exists()]
        if faltan:
            errores.append(f"{nombre}: faltan fuentes {', '.join(faltan)}")
            continue
        try:
            actual = sello(tex, raiz)
        except KeyError as e:
            errores.append(f"{nombre}: {e.args[0]}")
            continue
        if sellos.get(nombre) != actual:
            errores.append(f"{nombre}: el SVG está desfasado respecto a sus fuentes (recompila)")
        errores.extend(revisar_svg(svg.read_text(encoding="utf-8"), nombre))
    for nombre in sellos:
        if not (raiz / TIKZ / f"{nombre}.tex").exists():
            errores.append(f"{nombre}: hay sello pero no existe {TIKZ}/{nombre}.tex")
    return errores


# ---------------------------------------------------------------- datos y compilación

def _hojas(prefijo: str, valor, salida: list[tuple[str, float]]) -> None:
    if isinstance(valor, bool):
        return
    if isinstance(valor, (int, float)):
        salida.append((prefijo, float(valor)))
    elif isinstance(valor, dict):
        for k, v in valor.items():
            _hojas(f"{prefijo}.{k}", v, salida)
    elif isinstance(valor, list):
        for i, v in enumerate(valor, start=1):
            _hojas(f"{prefijo}.{i}", v, salida)


def macros_datos(tex: Path, raiz: Path) -> str:
    """Define \\fimdato{archivo.ruta} para cada número de los JSON citados.

    Las listas se indexan desde 1 (``f01.e01.principales_MPa.1``). Una clave
    inexistente detiene la compilación con un mensaje claro.
    """
    lineas = ["% Generado por compilar_tikz.py: números de data/referencia (ADR-002)."]
    for ruta in json_de(tex, raiz):
        hojas: list[tuple[str, float]] = []
        _hojas(ruta.stem, json.loads(ruta.read_text(encoding="utf-8")), hojas)
        for clave, v in hojas:
            lineas.append(f"\\expandafter\\def\\csname fimdato@{clave}\\endcsname{{{v:.10g}}}")
    return "\n".join(lineas) + "\n"


def compilar(tex: Path, raiz: Path, vista: Path | None = None) -> None:
    nombre = tex.stem
    errores = revisar_fuente(tex)
    if errores:
        raise SystemExit("ERROR:\n  " + "\n  ".join(errores))
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        shutil.copy(tex, tmp / tex.name)
        shutil.copy(raiz / TIKZ / ESTILO, tmp / ESTILO)
        for d in datos_de(tex, raiz):
            if not d.exists():
                raise SystemExit(f"ERROR: {tex.name} necesita {d.relative_to(raiz)}; genera los datos con FIM.jl")
            (tmp / "datos").mkdir(exist_ok=True)
            shutil.copy(d, tmp / "datos" / d.name)
        for j in json_de(tex, raiz):
            if not j.exists():
                raise SystemExit(f"ERROR: {tex.name} cita {j.relative_to(raiz)}, que no existe")
        (tmp / "fim-datos.tex").write_text(macros_datos(tex, raiz), encoding="utf-8")
        r = subprocess.run(["pdflatex", "-interaction=nonstopmode", "-halt-on-error", tex.name],
                           cwd=tmp, capture_output=True, text=True)
        if r.returncode != 0:
            ultimas = "\n".join(r.stdout.splitlines()[-25:])
            raise SystemExit(f"ERROR compilando {nombre}:\n{ultimas}")
        r = subprocess.run(["pdftocairo", "-svg", f"{nombre}.pdf", f"{nombre}.svg"],
                           cwd=tmp, capture_output=True, text=True)
        if r.returncode != 0:
            raise SystemExit(f"ERROR convirtiendo {nombre} a SVG:\n{r.stderr}")
        try:
            svg = tematizar((tmp / f"{nombre}.svg").read_text(encoding="utf-8"), nombre, paleta(raiz))
        except ValueError as e:
            raise SystemExit(f"ERROR: {e}") from None
        errores = revisar_svg(svg, nombre)
        if errores:
            raise SystemExit("ERROR:\n  " + "\n  ".join(errores))
        (raiz / TIKZ / f"{nombre}.svg").write_text(svg, encoding="utf-8")
        if vista is not None:
            vista.mkdir(parents=True, exist_ok=True)
            subprocess.run(["pdftocairo", "-png", "-r", "110", "-singlefile", f"{nombre}.pdf",
                            str(vista / nombre)], cwd=tmp, check=True)


def main(argv: list[str]) -> int:
    if "--comprobar" in argv:
        errores = comprobar()
        for e in errores:
            print("ERROR:", e)
        if not errores:
            print(f"Figuras TikZ coherentes ({len(figuras(RAIZ))}).")
        return 1 if errores else 0
    forzar = "--forzar" in argv
    vista = None
    if "--vista" in argv:
        i = argv.index("--vista")
        vista = Path(argv[i + 1])
        argv = argv[:i] + argv[i + 2:]
        forzar = True
    nombres = [a for a in argv if not a.startswith("--")]
    sellos = leer_sellos(RAIZ)
    for tex in figuras(RAIZ):
        if nombres and tex.stem not in nombres:
            continue
        s = sello(tex, RAIZ)
        if not forzar and sellos.get(tex.stem) == s and (RAIZ / TIKZ / f"{tex.stem}.svg").exists():
            print("al día:", tex.stem)
            continue
        print("compilando:", tex.stem)
        compilar(tex, RAIZ, vista)
        sellos[tex.stem] = s
    guardar_sellos(RAIZ, sellos)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
