"""Separación entre validación informática y científica, y código publicado = probado.

- Ningún script, workflow ni módulo JS puede escribir `aprobado-docente`: el
  estado científico lo asigna solo una persona en _versiones.yml.
- estado_informatico.py solo produce comprobaciones informáticas.
- Todo fichero que muestra `{{< codigo archivo=... >}}` está citado en algún test.
"""

from pathlib import Path
import re
import sys
import unittest

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / "scripts"))
import estado_informatico  # noqa: E402

EXCLUIDAS = {"privado", "planificacion", "_book", "_book-pruebas", "node_modules", ".git", ".quarto",
            ".claude"}  # .claude/worktrees/: worktrees de las sesiones paralelas


def ficheros(patrones):
    for patron in patrones:
        for p in RAIZ.glob(patron):
            if p.is_file() and not (set(p.relative_to(RAIZ).parts) & EXCLUIDAS):
                yield p


class EstadoCientificoTests(unittest.TestCase):
    def test_ningun_script_eleva_el_estado_a_aprobado_docente(self):
        sospechosos = []
        for p in ficheros(["scripts/**/*", ".github/**/*", "assets/js/**/*.js", "_extensions/**/*.lua"]):
            if p.name == "estado_capitulo.lua":
                continue  # solo lo muestra; nunca lo escribe
            if "aprobado-docente" in p.read_text(encoding="utf-8", errors="ignore"):
                sospechosos.append(str(p.relative_to(RAIZ)))
        self.assertEqual(sospechosos, [])

    def test_estado_informatico_no_contiene_estado_cientifico(self):
        datos = estado_informatico.construir({"render": "ok", "tests": "fallo"}, ["F04"])
        self.assertEqual(set(datos["F04"]), set(estado_informatico.COMPROBACIONES))
        self.assertEqual(datos["F04"]["navegador"], "pendiente")
        with self.assertRaises(ValueError):
            estado_informatico.construir({"estado": "aprobado-docente"}, ["F04"])
        with self.assertRaises(ValueError):
            estado_informatico.construir({"render": "validado"}, ["F04"])

    def test_capitulos_de_prueba_solo_si_se_piden(self):
        self.assertNotIn("PRUEBA", estado_informatico.capitulos())
        self.assertIn("PRUEBA", estado_informatico.capitulos(incluir_pruebas=True))


class CodigoProbadoTests(unittest.TestCase):
    def test_todo_codigo_mostrado_esta_citado_en_un_test(self):
        citados = set()
        for qmd in ficheros(["**/*.qmd"]):
            for m in re.finditer(r'\{\{<\s*codigo\s+[^>]*archivo="([^"]+)"', qmd.read_text(encoding="utf-8")):
                citados.add(m.group(1))
        self.assertTrue(citados, "la página de pruebas debería mostrar al menos un fichero")
        textos_test = "\n".join(
            p.read_text(encoding="utf-8", errors="ignore")
            for p in ficheros(["tests/**/*.py", "assets/js/**/*.test.js", "code/**/test/**/*", "tests/**/*.jl"]))
        sin_test = [c for c in sorted(citados) if c not in textos_test and Path(c).name not in textos_test]
        self.assertEqual(sin_test, [], "ficheros mostrados en el libro sin ningún test que los ejecute")


if __name__ == "__main__":
    unittest.main()
