"""Escribe _estado-informatico.json con el resultado de las comprobaciones de CI.

Es el estado de COMPROBACIÓN INFORMÁTICA (render, tests, datos, accesibilidad,
navegador), independiente del estado científico y editorial: este script nunca
lee ni escribe el estado científico (_versiones.yml), que solo asigna una persona.

Uso (en CI, tras cada paso):
  python3 scripts/estado_informatico.py --render ok --tests ok --datos ok \
      --accesibilidad ok --navegador fallo [--incluir-pruebas]
Código original de FIM (MIT).
"""

import argparse
import json
import re
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
COMPROBACIONES = ("render", "tests", "datos", "accesibilidad", "navegador")
VALORES = ("ok", "fallo", "pendiente")


def capitulos(incluir_pruebas=False):
    ids = set()
    for qmd in RAIZ.rglob("*.qmd"):
        rel = qmd.relative_to(RAIZ)
        if rel.parts[0] in {"privado", "planificacion", "_book", "_book-pruebas", "plantillas"}:
            continue
        if any(parte.startswith(".") for parte in rel.parts):
            continue  # p. ej. .claude/worktrees/ (worktrees de las sesiones paralelas)
        if rel.parts[0] == "pruebas" and not incluir_pruebas:
            continue
        m = re.search(r"^capitulo-id:\s*(\S+)", qmd.read_text(encoding="utf-8"), re.M)
        if m:
            ids.add(m.group(1))
    return sorted(ids)


def construir(resultados, ids):
    for clave, valor in resultados.items():
        if clave not in COMPROBACIONES or valor not in VALORES:
            raise ValueError(f"comprobación o valor no válido: {clave}={valor}")
    return {i: {c: resultados.get(c, "pendiente") for c in COMPROBACIONES} for i in ids}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for c in COMPROBACIONES:
        parser.add_argument(f"--{c}", choices=VALORES, default="pendiente")
    parser.add_argument("--incluir-pruebas", action="store_true")
    parser.add_argument("--salida", type=Path, default=RAIZ / "_estado-informatico.json")
    args = parser.parse_args()
    datos = construir({c: getattr(args, c) for c in COMPROBACIONES}, capitulos(args.incluir_pruebas))
    args.salida.write_text(json.dumps(datos, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Estado informático de {len(datos)} capítulos en {args.salida.name}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
