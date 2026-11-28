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
        generadas = texto.count("{{< temario grafico >}}")
        self.assertEqual(len(re.findall(r"::: \{#fig-portada-", texto)), len(figuras) + generadas,
                         "cada figura, también la generada desde temario.toml, con su pie")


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


def duracion(minutos):
    h, m = divmod(round(minutos), 60)
    return f"{m}\u00a0min" if h == 0 else (f"{h}\u00a0h" if m == 0 else f"{h}\u00a0h {m}\u00a0min")


class TemarioEnPortada(unittest.TestCase):
    def test_index_no_teclea_dedicaciones(self):
        texto = (RAIZ / "index.qmd").read_text(encoding="utf-8")
        sin_shortcodes = re.sub(r"\{\{<[^>]*>\}\}", "", texto)
        self.assertNotRegex(sin_shortcodes, r"\d+\s*(h|min)\b[^\n]{0,20}(antes|después|autónomas|presenciales)")
        for k in range(1, 6):
            self.assertIn(f"{{{{< temario F0{k} antes >}}}} antes · {{{{< temario F0{k} despues >}}}} después", texto)
        self.assertIn("{{< temario grafico >}}", texto)

    @unittest.skipUnless(QUARTO, "quarto no disponible")
    def test_cifras_iguales_que_tomllib(self):
        import shutil
        import subprocess
        import tempfile
        import tomllib
        datos = tomllib.loads((RAIZ / "temario.toml").read_text(encoding="utf-8"))
        unidades = {u["id"]: u for u in datos["unidad"]}
        esperado = {}
        for uid, u in unidades.items():
            if uid == "F00":
                esperado[f"{uid} autonomo"] = sum(a["minutos"] for a in u["autonomo"])
            else:
                esperado[f"{uid} antes"] = u["antes_minutos"]
                esperado[f"{uid} despues"] = u["despues_minutos"]
                esperado[f"{uid} sesion"] = sum(a["minutos"] for a in u["sesion"])
        con_sesion = [u for k, u in unidades.items() if k != "F00"]
        esperado["total antes"] = sum(u["antes_minutos"] for u in con_sesion)
        esperado["total despues"] = sum(u["despues_minutos"] for u in con_sesion)
        esperado["total presencial"] = sum(sum(a["minutos"] for a in u["sesion"]) for u in con_sesion)
        esperado["total autonomo"] = esperado["F00 autonomo"] + esperado["total antes"] + esperado["total despues"]
        self.assertEqual(esperado["total autonomo"], datos["bloque"]["horas_autonomas"] * 60)
        cuerpo = "\n\n".join(f"[{clave}]: [{{{{< temario {clave} >}}}}]{{.dato}}" for clave in esperado)
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            shutil.copytree(RAIZ / "_extensions", tmp / "_extensions")
            (tmp / "data").mkdir()
            shutil.copy(RAIZ / "data" / "fotos.yml", tmp / "data" / "fotos.yml")
            shutil.copy(RAIZ / "temario.toml", tmp / "temario.toml")
            (tmp / "_quarto.yml").write_text("project:\n  type: default\nfilters:\n  - fim\n", encoding="utf-8")
            (tmp / "doc.qmd").write_text(f"---\ntitle: p\n---\n\n{cuerpo}\n\n{{{{< temario grafico >}}}}\n",
                                         encoding="utf-8")
            r = subprocess.run([QUARTO, "render", "doc.qmd"], cwd=tmp, capture_output=True, text=True, timeout=180)
            self.assertEqual(r.returncode, 0, (r.stdout + r.stderr)[-1500:])
            html = (tmp / "doc.html").read_text(encoding="utf-8").replace("&nbsp;", "\u00a0")
        for clave, minutos in esperado.items():
            with self.subTest(clave):
                self.assertIn(f'[{clave}]: <span class="dato">{duracion(minutos)}</span>', html)
        self.assertIn('id="fim-temario"', html)
        self.assertIn('role="img"', html)
        self.assertNotRegex(html, r"\d\.\d\u00a0min", "sin minutos decimales")

    def test_temario_mal_usado_hace_fallar_el_render(self):
        if not QUARTO:
            self.skipTest("quarto no disponible")
        for nombre, cuerpo in {"unidad desconocida": "{{< temario F09 antes >}}",
                               "campo no válido": "{{< temario F01 cuando >}}",
                               "F00 no tiene después": "{{< temario F00 despues >}}"}.items():
            with self.subTest(nombre):
                codigo, salida = render_minimo(cuerpo, extra={"temario.toml": (RAIZ / "temario.toml").read_text(
                    encoding="utf-8")})
                self.assertNotEqual(codigo, 0, salida[-600:])
                self.assertIn("ERROR [fim] temario:", salida)


if __name__ == "__main__":
    unittest.main()
