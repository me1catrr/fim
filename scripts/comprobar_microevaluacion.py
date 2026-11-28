"""Comprueba la cobertura de la microevaluación formativa en los capítulos.

Directriz del profesor (2026-11-28): cada subsección conceptual de un capítulo
lleva al menos una actividad breve de autocomprobación (un `::: {.ejercicio}`
o un `{{< pregunta … >}}`), salvo que su título declare una excepción
justificada con `{.agrupada motivo="…"}`.

Se revisan los `###` y los `##` sin subsecciones de `chapters/**/*.qmd`. Quedan
fuera los apartados no conceptuales de la plantilla (objetivos, antes de clase,
trabajo posterior, autoevaluación, profundizar, referencias y guion). Código
original de FIM (MIT). Uso: python3 scripts/comprobar_microevaluacion.py
"""

import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
EXCLUIDOS = ("objetivos", "antes de venir", "antes de clase", "trabajo posterior",
             "autoevaluación", "para profundizar", "referencias", "guion de la sesión")
ACTIVIDAD = re.compile(r"(^:::+\s*\{[^}]*\.ejercicio\b)|(\{\{<\s*pregunta\b)", re.M)
TITULO = re.compile(r"^(#{2,3})\s+(.*?)\s*(\{[^}]*\})?\s*$")


def secciones(texto):
    """[(nivel, título, atributos, cuerpo)] de los ## y ### (fuera de bloques de código)."""
    lista, actual, dentro_codigo = [], None, False
    for linea in texto.splitlines():
        if linea.lstrip().startswith("```"):
            dentro_codigo = not dentro_codigo
        m = None if dentro_codigo else TITULO.match(linea)
        if m:
            actual = [len(m.group(1)), m.group(2), m.group(3) or "", []]
            lista.append(actual)
        elif actual is not None:
            actual[3].append(linea)
    return [(n, t, a, "\n".join(c)) for n, t, a, c in lista]


def sin_actividad(texto):
    """Títulos de las subsecciones conceptuales que no tienen ninguna actividad."""
    faltan = []
    secs = secciones(texto)
    for i, (nivel, titulo, attrs, cuerpo) in enumerate(secs):
        if any(clave in titulo.lower() for clave in EXCLUIDOS):
            continue
        if nivel == 2 and i + 1 < len(secs) and secs[i + 1][0] == 3:
            continue  # un ## con subsecciones se evalúa en sus ###
        if nivel == 3:
            padre = next((s for s in reversed(secs[:i]) if s[0] == 2), None)
            if padre and any(clave in padre[1].lower() for clave in EXCLUIDOS):
                continue  # ### dentro de un apartado no conceptual
        if ".agrupada" in attrs:
            if not re.search(r'motivo="[^"]+"', attrs):
                faltan.append(f"{titulo} (excepción .agrupada sin motivo)")
            continue
        if not ACTIVIDAD.search(cuerpo):
            faltan.append(titulo)
    return faltan


def main():
    capitulos = sorted((RAIZ / "chapters").glob("**/*.qmd"))
    errores = 0
    for qmd in capitulos:
        if qmd.name.startswith("_"):
            continue
        for titulo in sin_actividad(qmd.read_text(encoding="utf-8")):
            errores += 1
            print(f"ERROR: {qmd.relative_to(RAIZ)}: «{titulo}» sin actividad de autocomprobación")
    if errores:
        return 1
    print(f"Microevaluación: {len(capitulos)} ficheros de capítulo revisados. OK.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
