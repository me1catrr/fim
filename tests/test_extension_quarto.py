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


def render_minimo(cuerpo, cabecera="", extra=None, ruta="doc.qmd"):
    """Renderiza un documento suelto con la extensión; devuelve (código, salida)."""
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        shutil.copytree(RAIZ / "_extensions", tmp / "_extensions")
        (tmp / "data").mkdir()
        shutil.copy(RAIZ / "data" / "fotos.yml", tmp / "data" / "fotos.yml")
        (tmp / "_quarto.yml").write_text("project:\n  type: default\nfilters:\n  - fim\n", encoding="utf-8")
        for nombre, contenido in (extra or {}).items():
            auxiliar = tmp / nombre
            auxiliar.parent.mkdir(parents=True, exist_ok=True)
            auxiliar.write_text(contenido, encoding="utf-8")
        doc = tmp / ruta
        doc.parent.mkdir(parents=True, exist_ok=True)
        doc.write_text(f"---\ntitle: prueba\n{cabecera}---\n\n{cuerpo}\n", encoding="utf-8")
        r = subprocess.run([QUARTO, "render", ruta], cwd=tmp, capture_output=True,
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
        "caja cultural sin fuentes": ("::: {.historia}\nTexto sin referencias.\n:::", "", {}),
        "desbloquea fuera de una predicción": ('::: {#e1 .ejercicio tipo="vf" respuesta="v" desbloquea="x"}\nx\n:::', "", {}),
        "duración no válida": ('::: {#e1 .ejercicio tipo="vf" respuesta="v" duracion="30"}\nx\n:::', "", {}),
        "estado de capítulo no válido": (
            "x", "capitulo-id: F09\nversiones:\n  F09:\n    version: '0.1'\n    estado: validado\n", {}),
    }

    def test_cada_contrato_mal_formado_hace_fallar_el_render(self):
        for nombre, (cuerpo, cabecera, extra) in self.CASOS.items():
            with self.subTest(nombre):
                codigo, salida = render_minimo(cuerpo, cabecera, extra)
                self.assertNotEqual(codigo, 0, f"«{nombre}» debería fallar:\n{salida[-800:]}")

    CAPITULO_REF = {"refs/f99.json": '{"a": {"b": 12.5}}'}
    CASOS_CAPITULO = {
        "numérico de capítulo sin fuente": (
            '::: {#e1 .ejercicio tipo="numerico" respuesta="1"}\nx\n\n::: pista\np\n:::\n\n::: solucion\ns\n:::\n:::'),
        "intentos en un capítulo": (
            '::: {#e1 .ejercicio tipo="vf" respuesta="v" intentos="2"}\nx\n\n::: solucion\ns\n:::\n:::'),
        "ejercicio de capítulo sin solución": ('::: {#e1 .ejercicio tipo="vf" respuesta="v"}\nx\n:::'),
        "opción sin retroalimentación": (
            '::: {#e1 .ejercicio tipo="opcion" respuesta="1"}\nx\n\n::: opciones\n1. A\n2. B\n   - porque no\n:::\n\n::: solucion\ns\n:::\n:::'),
        "numérico sin pista ni diagnóstico": (
            '::: {#e1 .ejercicio tipo="numerico" fuente="f99 a.b"}\nx\n\n::: solucion\ns\n:::\n:::'),
        "diagnóstico «valor» tecleado en un capítulo": (
            '::: {#e1 .ejercicio tipo="numerico" fuente="f99 a.b"}\nx\n\n'
            '::: {.diagnostico caso="valor" valor="25"}\nd\n:::\n\n::: solucion\ns\n:::\n:::'),
        "diagnóstico «valor» con fuente y valor a la vez": (
            '::: {#e1 .ejercicio tipo="numerico" fuente="f99 a.b"}\nx\n\n'
            '::: {.diagnostico caso="valor" valor="25" fuente="f99 a.c"}\nd\n:::\n\n::: solucion\ns\n:::\n:::'),
        "diagnóstico «valor» con fuente inexistente": (
            '::: {#e1 .ejercicio tipo="numerico" fuente="f99 a.b"}\nx\n\n'
            '::: {.diagnostico caso="valor" fuente="f99 a.z"}\nd\n:::\n\n::: solucion\ns\n:::\n:::'),
    }

    def test_reglas_pedagogicas_en_los_capitulos(self):
        for nombre, cuerpo in self.CASOS_CAPITULO.items():
            with self.subTest(nombre):
                codigo, salida = render_minimo(cuerpo, "fim-referencia: refs\n", self.CAPITULO_REF,
                                               ruta="chapters/f99/index.qmd")
                self.assertNotEqual(codigo, 0, f"«{nombre}» debería fallar:\n{salida[-800:]}")

    def test_ejercicio_de_capitulo_correcto_con_fuente(self):
        cuerpo = ('::: {#e1 .ejercicio tipo="numerico" fuente="f99 a.b" unidad="kN" duracion="2"}\nx\n\n'
                  '::: {.diagnostico caso="signo"}\nd\n:::\n\n::: solucion\ns\n:::\n:::')
        codigo, salida = render_minimo(cuerpo, "fim-referencia: refs\n", self.CAPITULO_REF,
                                       ruta="chapters/f99/index.qmd")
        self.assertEqual(codigo, 0, salida[-800:])

    def test_diagnostico_valor_desde_el_json(self):
        cuerpo = ('::: {#e1 .ejercicio tipo="numerico" fuente="f99 a.b" unidad="kN"}\nx\n\n'
                  '::: {.diagnostico caso="valor" fuente="f99 a.c"}\nd\n:::\n\n::: solucion\ns\n:::\n:::')
        extra = {"refs/f99.json": '{"a": {"b": 12.5, "c": 25}}'}
        codigo, salida = render_minimo(cuerpo, "fim-referencia: refs\n", extra, ruta="chapters/f99/index.qmd")
        self.assertEqual(codigo, 0, salida[-800:])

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
                      "bloque-cultural", "fim-fuentes", "ej-duracion", 'data-desbloquea="prueba-interactivo"',
                      'data-fuente="componentes voladizo.flecha_mm"',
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
            p.relative_to(libro).parts[0] in {"pruebas", "plantillas", "tests", "proyecto"}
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
