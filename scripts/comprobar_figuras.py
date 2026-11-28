"""Informe de cobertura gráfica de los capítulos (directiva del 2026-11-28).

Directiva del profesor (PR #20, «máxima densidad gráfica»): todas las secciones
y subsecciones, de teoría y de prácticas, llevan tantas figuras y gráficos
explicativos como sea posible, cada uno con función didáctica (ADR-014).

Este script lista las subsecciones de `chapters/**/*.qmd` que no tienen
ninguna figura, interactivo ni diagrama. Una excepción se declara en el título
con `{.sin-figura motivo="…"}`.

Cuenta como figura:
  * un div de figura de Quarto `::: {#fig-…}` o una imagen `![…](…)`;
  * un SVG propio `<svg class="fim-fig …">` (también dentro de un include de
    `assets/figures/`);
  * los shortcodes `{{< tikz … >}}` y `{{< foto … >}}`;
  * un bloque `{ojs}`, `{mermaid}` o `{dot}`.

Los `{{< include … >}}` se resuelven antes de analizar el capítulo, relativos
al fichero que los incluye, de forma recursiva y sin ciclos (F01–F04 ponen sus
figuras en parciales `figuras/_fig-*.qmd`). Un include inexistente o un ciclo
se avisan y el texto del include se conserva tal cual.

Se revisan los `###` y los `##` sin subsecciones (como en
comprobar_microevaluacion.py, cuyo analizador de secciones se reutiliza).
Quedan fuera los objetivos, las referencias y el guion de la sesión.

Modo **informe** por defecto: lista lo que falta y termina con 0. Con
`--estricto` termina con 1 si falta alguna figura o una excepción no tiene
motivo (para cuando el profesor lo haga obligatorio).

Código original de FIM (MIT). Uso: python3 scripts/comprobar_figuras.py [--estricto]
"""

import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / "scripts"))
from comprobar_microevaluacion import secciones  # noqa: E402

EXCLUIDOS = ("objetivos", "referencias", "guion de la sesión")
INCLUDE = re.compile(r"^(\s*)\{\{<\s*include\s+(\S+?)\s*>\}\}\s*$")


def expandir(ruta, avisos, pila=()):
    """Texto de ``ruta`` con sus includes resueltos (fuera de los bloques de código)."""
    ruta = Path(ruta).resolve()
    if ruta in pila:
        cadena = " → ".join(p.name for p in (*pila, ruta))
        avisos.append(f"include circular: {cadena}")
        return ""
    salida, dentro_codigo = [], False
    for linea in ruta.read_text(encoding="utf-8").splitlines():
        if linea.lstrip().startswith("```"):
            dentro_codigo = not dentro_codigo
        m = None if dentro_codigo else INCLUDE.match(linea)
        if m:
            destino = (ruta.parent / m.group(2)).resolve()
            if destino.is_file():
                salida.append(expandir(destino, avisos, (*pila, ruta)))
                continue
            avisos.append(f"{ruta.name}: no existe el include {m.group(2)}")
        salida.append(linea)
    return "\n".join(salida)
FIGURA = re.compile(
    r"(^:::+\s*\{[^}]*#fig-)"                      # figura de Quarto
    r"|(!\[[^\]]*\]\([^)]+\))"                      # imagen Markdown
    r"|(<svg\b[^>]*\bclass=\"[^\"]*\bfim-fig\b)"     # SVG propio
    r"|(\{\{<\s*(?:tikz|foto)\b)"                   # TikZ y fotografías
    r"|(\{\{<\s*include\s+\S*assets/figures/)"       # figura incluida
    r"|(^```+\s*\{(?:ojs|mermaid|dot)\b)",           # interactivo o diagrama
    re.M)


def cobertura(texto):
    """[(título, estado)] de las subsecciones revisadas.

    estado: «figura», «excepción», «excepción sin motivo» o «falta».
    """
    resultado = []
    secs = secciones(texto)
    for i, (nivel, titulo, attrs, cuerpo) in enumerate(secs):
        if any(clave in titulo.lower() for clave in EXCLUIDOS):
            continue
        if nivel == 2 and i + 1 < len(secs) and secs[i + 1][0] == 3:
            continue  # un ## con subsecciones se evalúa en sus ###
        if nivel == 3:
            padre = next((s for s in reversed(secs[:i]) if s[0] == 2), None)
            if padre and any(clave in padre[1].lower() for clave in EXCLUIDOS):
                continue
        if FIGURA.search(cuerpo):
            resultado.append((titulo, "figura"))
        elif ".sin-figura" in attrs:
            con_motivo = re.search(r'motivo="[^"]+"', attrs)
            resultado.append((titulo, "excepción" if con_motivo else "excepción sin motivo"))
        else:
            resultado.append((titulo, "falta"))
    return resultado


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    estricto = "--estricto" in argv
    capitulos = [q for q in sorted((RAIZ / "chapters").glob("**/*.qmd")) if not q.name.startswith("_")]
    total = con_figura = pendientes = 0
    for qmd in capitulos:
        avisos = []
        texto = expandir(qmd, avisos)
        for aviso in avisos:
            pendientes += 1
            print(f"{'ERROR' if estricto else 'AVISO'}: {qmd.relative_to(RAIZ)}: {aviso}")
        for titulo, estado in cobertura(texto):
            total += 1
            if estado == "figura":
                con_figura += 1
            elif estado in ("falta", "excepción sin motivo"):
                pendientes += 1
                nivel = "ERROR" if estricto else "AVISO"
                detalle = ("sin figura, interactivo ni diagrama" if estado == "falta"
                           else "excepción .sin-figura sin motivo")
                print(f"{nivel}: {qmd.relative_to(RAIZ)}: «{titulo}» {detalle}")
    modo = "estricto" if estricto else "informe"
    print(f"Cobertura gráfica ({modo}): {con_figura} de {total} subsecciones con figura; "
          f"{pendientes} pendientes en {len(capitulos)} ficheros de capítulo.")
    return 1 if (estricto and pendientes) else 0


if __name__ == "__main__":
    sys.exit(main())
