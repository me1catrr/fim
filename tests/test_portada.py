"""Pruebas de la portada (index.qmd) y del shortcode estado.lua."""

from pathlib import Path
import re
import sys
import unittest

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_extension_quarto import QUARTO, render_minimo  # noqa: E402

VERSIONES = 'versiones:\n  F01:\n    version: "0.2"\n    estado: revision-cientifica\n'


class Portada(unittest.TestCase):
    def test_estado_no_duplica_la_tabla_de_estados(self):
        texto = (RAIZ / "_extensions/fim/estado.lua").read_text(encoding="utf-8")
        self.assertIn("estado_capitulo.lua", texto, "lee los estados de su única fuente")
        self.assertNotRegex(texto, r'\["(borrador-ia|revision-[a-z]+)"\]')

    def test_index_lee_el_estado_y_no_lo_teclea(self):
        texto = (RAIZ / "index.qmd").read_text(encoding="utf-8")
        for k in range(6):
            self.assertIn(f"{{{{< estado F0{k} >}}}}", texto)
        self.assertNotRegex(texto, r"`?borrador-ia`?|revision-cientifica|aprobado-docente")

    def test_index_tiene_figuras_didacticas_accesibles(self):
        texto = (RAIZ / "index.qmd").read_text(encoding="utf-8")
        figuras = re.findall(r'<svg class="fim-fig"[^>]*>\s*<title>[^<]+</title>\s*<desc>', texto)
        self.assertGreaterEqual(len(figuras), 3, "anatomía, recorrido y lenguaje gráfico")
        self.assertEqual(len(re.findall(r"::: \{#fig-portada-", texto)), len(figuras), "cada figura con su pie")


@unittest.skipUnless(QUARTO, "quarto no disponible")
class ShortcodeEstado(unittest.TestCase):
    def test_estado_desde_versiones_y_en_preparacion(self):
        import shutil
        import subprocess
        import tempfile
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            shutil.copytree(RAIZ / "_extensions", tmp / "_extensions")
            (tmp / "data").mkdir()
            shutil.copy(RAIZ / "data" / "fotos.yml", tmp / "data" / "fotos.yml")
            (tmp / "chapters/f01-prueba").mkdir(parents=True)
            (tmp / "chapters/f01-prueba/index.qmd").write_text("---\ntitle: F01\n---\n", encoding="utf-8")
            (tmp / "_quarto.yml").write_text("project:\n  type: default\nfilters:\n  - fim\n", encoding="utf-8")
            (tmp / "doc.qmd").write_text(f"---\ntitle: p\n{VERSIONES}---\n\n[{{{{< estado F01 >}}}}]\n\n"
                                         "[{{< estado F02 >}}]\n", encoding="utf-8")
            r = subprocess.run([QUARTO, "render", "doc.qmd"], cwd=tmp, capture_output=True, text=True, timeout=180)
            self.assertEqual(r.returncode, 0, (r.stdout + r.stderr)[-1500:])
            html = (tmp / "doc.html").read_text(encoding="utf-8")
        self.assertRegex(html, r'data-estado="revision-cientifica"[^>]*>En revisión científica · v0\.2<')
        self.assertRegex(html, r'data-estado="preparacion"[^>]*>En preparación<')
        self.assertIn("Abrir F01 →", html)
        self.assertEqual(html.count("Abrir F0"), 1, "sin página ni entrada, no hay enlace")

    def test_estado_mal_formado_hace_fallar_el_render(self):
        casos = {
            "estado desconocido": ("{{< estado F01 >}}", 'versiones:\n  F01:\n    estado: aprobado\n'),
            "identificador no válido": ("{{< estado F9 >}}", ""),
        }
        for nombre, (cuerpo, cabecera) in casos.items():
            with self.subTest(nombre):
                codigo, salida = render_minimo(cuerpo, cabecera=cabecera)
                self.assertNotEqual(codigo, 0, salida[-600:])
                self.assertIn("ERROR [fim] estado:", salida)


if __name__ == "__main__":
    unittest.main()
