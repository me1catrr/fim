"""Pruebas de configuración de la extensión _extensions/fim con Quarto real.

1. Cada contrato mal formado hace FALLAR el render (no se publica nada roto).
2. El perfil de pruebas ejecuta todos los filtros y shortcodes (marcas en el HTML).
3. El libro no publica pruebas/, plantillas/, tests JS ni fotos en un render normal.

Requiere `quarto`; si no está, se omiten. Tardan unos segundos por render.
"""

import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

RAIZ = Path(__file__).resolve().parents[1]
QUARTO = shutil.which("quarto")


def entorno_sin_fotos():
    env = dict(os.environ)
    env.pop("FIM_FOTOS_LOCALES", None)
    return env


def render_minimo(cuerpo, cabecera="", extra=None):
    """Renderiza un documento suelto con la extensión; devuelve (código, salida)."""
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        shutil.copytree(RAIZ / "_extensions", tmp / "_extensions")
        (tmp / "data").mkdir()
        shutil.copy(RAIZ / "data" / "fotos.yml", tmp / "data" / "fotos.yml")
        (tmp / "_quarto.yml").write_text("project:\n  type: default\nfilters:\n  - fim\n", encoding="utf-8")
        for nombre, contenido in (extra or {}).items():
            ruta = tmp / nombre
            ruta.parent.mkdir(parents=True, exist_ok=True)
            ruta.write_text(contenido, encoding="utf-8")
        (tmp / "doc.qmd").write_text(f"---\ntitle: prueba\n{cabecera}---\n\n{cuerpo}\n", encoding="utf-8")
        r = subprocess.run([QUARTO, "render", "doc.qmd"], cwd=tmp, capture_output=True,
                           text=True, env=entorno_sin_fotos(), timeout=180)
        return r.returncode, r.stdout + r.stderr


@unittest.skipUnless(QUARTO, "quarto no disponible")
class ContratoEstrictoTests(unittest.TestCase):
    CASOS = {
        "tipo desconocido": ('::: {#e1 .ejercicio tipo="adivinanza"}\nx\n:::', "", {}),
        "numérico sin respuesta": ('::: {#e1 .ejercicio tipo="numerico"}\nx\n:::', "", {}),
        "unidad fuera de la tabla": ('::: {#e1 .ejercicio tipo="numerico" respuesta="1" unidad="kg"}\nx\n:::', "", {}),
        "tolerancia negativa": ('::: {#e1 .ejercicio tipo="numerico" respuesta="1" tol="-1"}\nx\n:::', "", {}),
        "caso de diagnóstico inválido": (
            '::: {#e1 .ejercicio tipo="numerico" respuesta="1"}\nx\n\n::: {.diagnostico caso="magia"}\ny\n:::\n:::', "", {}),
        "factor sin número": (
            '::: {#e1 .ejercicio tipo="numerico" respuesta="1"}\nx\n\n::: {.diagnostico caso="factor"}\ny\n:::\n:::', "", {}),
        "ejercicio sin id": ('::: {.ejercicio tipo="vf" respuesta="v"}\nx\n:::', "", {}),
        "clase de dato desconocida": ('::: {.clase-dato clase="INVENTADO"}\nx\n:::', "", {}),
        "región de código inexistente": (
            '{{< codigo archivo="ej.py" region="nada" >}}', "", {"ej.py": "# region algo\nx = 1\n# endregion\n"}),
        "cifra inexistente en el JSON": (
            "{{< num ref a.b >}}", "fim-referencia: refs\n", {"refs/ref.json": '{"a": {"c": 1}}'}),
        "foto desconocida": ("{{< foto FOT-99 >}}", "", {}),
        "clave desconocida en el banco": (
            "{{< pregunta q1 >}}", "preguntas: banco.yml\n",
            {"banco.yml": "preguntas:\n  - id: q1\n    tipo: vf\n    respuesta: v\n    enunciado: x\n    pistaz: [a]\n"}),
        "estado de capítulo no válido": (
            "x", "capitulo-id: F09\nversiones:\n  F09:\n    version: '0.1'\n    estado: validado\n", {}),
    }

    def test_cada_contrato_mal_formado_hace_fallar_el_render(self):
        for nombre, (cuerpo, cabecera, extra) in self.CASOS.items():
            with self.subTest(nombre):
                codigo, salida = render_minimo(cuerpo, cabecera, extra)
                self.assertNotEqual(codigo, 0, f"«{nombre}» debería fallar:\n{salida[-800:]}")

    def test_un_documento_correcto_renderiza(self):
        codigo, salida = render_minimo(
            '::: {#e1 .ejercicio tipo="numerico" respuesta="12.5" unidad="kN"}\nx\n\n'
            '::: {.diagnostico caso="signo"}\ny\n:::\n:::\n\n{{< foto FOT-03 >}}')
        self.assertEqual(codigo, 0, salida[-800:])


@unittest.skipUnless(QUARTO, "quarto no disponible")
class RenderProyectoTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        for args in (["render"], ["render", "--profile", "pruebas"]):
            r = subprocess.run([QUARTO, *args], cwd=RAIZ, capture_output=True, text=True,
                               env=entorno_sin_fotos(), timeout=600)
            if r.returncode != 0:
                raise AssertionError(f"quarto {' '.join(args)} falló:\n{r.stderr[-1500:]}")

    def test_perfil_de_pruebas_ejecuta_filtros_y_shortcodes(self):
        html = (RAIZ / "_book-pruebas" / "pruebas" / "componentes.html").read_text(encoding="utf-8")
        for marca in ('data-fim-bloque="convenio"', 'data-clase-dato="HIP"', "bloque-profundizar",
                      "data-fim-codigo=", "data-fim-num=", 'class="ejercicio', 'class="ej-diagnostico',
                      'data-fim-estado="PRUEBA"', 'data-fim-foto-modo="alternativa"',
                      "assets/js/ejercicios.js"):
            self.assertIn(marca, html, marca)

    def test_rutas_de_recursos_resuelven_en_el_libro_y_en_el_perfil(self):
        for raiz in ("_book", "_book-pruebas"):
            self.assertTrue((RAIZ / raiz / "assets" / "css" / "fim.css").is_file(), raiz)
        self.assertTrue((RAIZ / "_book-pruebas" / "assets" / "js" / "ejercicios.js").is_file())
        self.assertTrue((RAIZ / "_book-pruebas" / "assets" / "js" / "ejercicios-core.js").is_file())

    def test_el_libro_no_publica_pruebas_plantillas_tests_ni_fotos(self):
        libro = RAIZ / "_book"
        prohibidos = [p for p in libro.rglob("*") if p.is_file() and (
            p.relative_to(libro).parts[0] in {"pruebas", "plantillas", "tests"}
            or p.name.endswith(".test.js") or "test" in p.relative_to(libro).parts[:-1]
            or "fotos-privadas" in p.relative_to(libro).parts)]
        self.assertEqual(prohibidos, [])
        for raiz in ("_book", "_book-pruebas"):
            anidadas = [d for d in (RAIZ / raiz).iterdir() if d.name.startswith("_book")]
            self.assertEqual(anidadas, [], f"salidas anidadas en {raiz}")
        self.assertFalse(list((RAIZ / "_book-pruebas").rglob("*.test.js")))
        self.assertFalse((RAIZ / "_book-pruebas" / "assets" / "fotos-privadas").exists(),
                         "sin FIM_FOTOS_LOCALES=1 no se publica ninguna foto")


if __name__ == "__main__":
    unittest.main()
