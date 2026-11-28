"""Pruebas del sistema gráfico común (ADR-014).

1. Cadena TikZ (scripts/compilar_tikz.py) sin LaTeX: sellos, tematización,
   reglas de legibilidad y coherencia de los SVG versionados (--comprobar).
2. Paleta: fim.sty usa los mismos valores que el tema claro; la biblioteca de
   símbolos solo usa tokens que existen en los dos temas.
3. Contrato de figura.lua y tikz.lua con Quarto real: cada figura mal formada
   hace fallar el render; una correcta sale accesible y con su biblioteca.

Las sellos y la comprobación se adaptan de resistencia@3b2d487,
pruebas/herramientas/test_compilar_tikz.py (MIT, © 2026 Rafael Castro Triguero).
"""

import json
from pathlib import Path
import re
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / "scripts"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import compilar_tikz as c  # noqa: E402
from test_extension_quarto import QUARTO, render_minimo  # noqa: E402

SVG = "{http://www.w3.org/2000/svg}"


def proyecto(tex="\\documentclass[12pt]{standalone}\n\\usepackage{fim}\n") -> Path:
    b = Path(tempfile.mkdtemp())
    (b / c.TIKZ).mkdir(parents=True)
    (b / c.REFERENCIA).mkdir(parents=True)
    (b / c.TIKZ / c.ESTILO).write_text((RAIZ / c.TIKZ / c.ESTILO).read_text(encoding="utf-8"), encoding="utf-8")
    (b / c.REFERENCIA / "f01.json").write_text('{"e01": {"eps_a_me": 500.0, "lista": [1, 2.5]}, "ok": true}',
                                               encoding="utf-8")
    (b / c.TIKZ / "f1.tex").write_text(tex, encoding="utf-8")
    return b


def svg_valido(b: Path, nombre="f1") -> None:
    (b / c.TIKZ / f"{nombre}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 50"><path id="fimtk-{nombre}-a"/></svg>',
        encoding="utf-8")


class SellosTikZ(unittest.TestCase):
    def test_sin_svg_falla(self):
        self.assertTrue(any("falta" in e for e in c.comprobar(proyecto())))

    def test_coherente_y_se_desfasa(self):
        b = proyecto()
        svg_valido(b)
        c.guardar_sellos(b, {"f1": c.sello(b / c.TIKZ / "f1.tex", b)})
        self.assertEqual(c.comprobar(b), [])
        (b / c.TIKZ / "f1.tex").write_text("\\documentclass[12pt]{standalone}\n\\usepackage{fim}\n% otro\n",
                                           encoding="utf-8")
        self.assertTrue(any("desfasado" in e for e in c.comprobar(b)))

    def test_el_estilo_forma_parte_del_sello(self):
        b = proyecto()
        tex = b / c.TIKZ / "f1.tex"
        s1 = c.sello(tex, b)
        (b / c.TIKZ / c.ESTILO).write_text("% otro estilo", encoding="utf-8")
        self.assertNotEqual(s1, c.sello(tex, b))

    def test_el_json_citado_forma_parte_del_sello_solo_si_se_cita(self):
        sin = proyecto()
        con = proyecto("\\documentclass[12pt]{standalone}\n\\usepackage{fim}\n\\fimdato{f01.e01.eps_a_me}\n")
        antes = [c.sello(b / c.TIKZ / "f1.tex", b) for b in (sin, con)]
        for b in (sin, con):
            (b / c.REFERENCIA / "f01.json").write_text('{"e01": {"eps_a_me": 1}}', encoding="utf-8")
        self.assertEqual(antes[0], c.sello(sin / c.TIKZ / "f1.tex", sin))
        self.assertNotEqual(antes[1], c.sello(con / c.TIKZ / "f1.tex", con))

    def test_el_sello_depende_solo_de_los_valores_citados(self):
        """Regenerar el JSON (huellas, valores no citados) no desfasa el SVG; un valor citado, sí."""
        b = proyecto("\\documentclass[12pt]{standalone}\n\\usepackage{fim}\n"
                     "\\fimdato{f01.e01.eps_a_me} \\fimdato{f01.e01.lista.2}\n% \\fimdato{f01.e01.comentada}\n")
        ref = b / c.REFERENCIA / "f01.json"
        tex = b / c.TIKZ / "f1.tex"
        datos = {"metadatos": {"huellas": {"generar_f01.jl": "sha256:aaa"}, "fecha": "2026-11-28"},
                 "e01": {"eps_a_me": 500.0, "eps_b_me": 300.0, "lista": [1, 2.5]}}
        ref.write_text(json.dumps(datos), encoding="utf-8")
        s0 = c.sello(tex, b)
        self.assertEqual(c.claves_fimdato(tex), ["f01.e01.eps_a_me", "f01.e01.lista.2"], "los comentarios no cuentan")
        datos["metadatos"]["huellas"]["generar_f01.jl"] = "sha256:bbb"
        datos["metadatos"]["fecha"] = "2026-11-29"
        datos["e01"]["eps_b_me"] = 301.0                     # no citado
        ref.write_text(json.dumps(datos, indent=2), encoding="utf-8")
        self.assertEqual(c.sello(tex, b), s0, "huellas, formato y valores no citados no cambian el sello")
        datos["e01"]["lista"][1] = 2.6                       # citado (lista desde 1)
        ref.write_text(json.dumps(datos), encoding="utf-8")
        self.assertNotEqual(c.sello(tex, b), s0, "un valor citado cambia el sello")

    def test_clave_citada_inexistente(self):
        b = proyecto("\\documentclass[12pt]{standalone}\n\\usepackage{fim}\n\\fimdato{f01.e01.no_existe}\n")
        svg_valido(b)
        self.assertTrue(any("no existe en f01.json" in e for e in c.comprobar(b)), c.comprobar(b))
        with self.assertRaises(KeyError):
            c.valor_citado(b, "f01.ok")                      # booleano: no es un número

    def test_las_tablas_de_datos_forman_parte_del_sello(self):
        b = proyecto()
        (b / c.DATOS).mkdir()
        (b / c.DATOS / "curva.dat").write_text("x y\n0 0\n", encoding="utf-8")
        tex = b / c.TIKZ / "f1.tex"
        tex.write_text("\\addplot table {datos/curva.dat};\n", encoding="utf-8")
        s1 = c.sello(tex, b)
        (b / c.DATOS / "curva.dat").write_text("x y\n0 1\n", encoding="utf-8")
        self.assertNotEqual(s1, c.sello(tex, b))

    def test_sello_huerfano(self):
        b = proyecto()
        c.guardar_sellos(b, {"fantasma": "x"})
        self.assertTrue(any("fantasma" in e for e in c.comprobar(b)))

    def test_macros_desde_el_json(self):
        b = proyecto("\\fimdato{f01.e01.eps_a_me}")
        m = c.macros_datos(b / c.TIKZ / "f1.tex", b)
        self.assertIn("\\csname fimdato@f01.e01.eps_a_me\\endcsname{500}", m)
        self.assertIn("fimdato@f01.e01.lista.2\\endcsname{2.5}", m)
        self.assertNotIn("fimdato@f01.ok", m, "los booleanos no son números")


class TematizacionTikZ(unittest.TestCase):
    TABLA = c.paleta(RAIZ)
    CAIRO = ('<?xml version="1.0" encoding="UTF-8"?>\n'
             '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
             'width="100pt" height="50pt" viewBox="0 0 100 50">\n<defs><g id="glyph-0-0"><path d="M0 0"/></g>'
             '<clipPath id="clip-1"><path d="M0 0h1v1z"/></clipPath></defs>\n'
             '<g fill="rgb(0%, 0%, 0%)"><use xlink:href="#glyph-0-0" x="1" y="2"/></g>\n'
             '<path fill="rgb(91.764706%, 94.117647%, 95.686275%)" stroke="rgb(5.882353%, 13.333333%, 20%)" '
             'clip-path="url(#clip-1)" d="M0 0"/>\n'
             '<path fill="none" stroke-width="1" stroke="rgb(69.019608%, 21.176471%, 10.196078%)" d="M1 1"/>\n'
             '</svg>\n')

    def test_paleta_igual_que_el_tema_claro(self):
        scss = (RAIZ / "assets/css/fim-claro.scss").read_text(encoding="utf-8")
        tokens = {k: v.upper() for k, v in re.findall(r"--(fim-fig-[\w-]+):\s*#([0-9a-fA-F]{6});", scss)}
        sty = {f"fim-fig-{n}": h.upper() for n, h in
               re.findall(r"\\definecolor\{fim([a-z]+)\}\{HTML\}\{([0-9A-Fa-f]{6})\}",
                          (RAIZ / c.TIKZ / c.ESTILO).read_text(encoding="utf-8"))}
        self.assertEqual(sty, tokens, "fim.sty y fim-claro.scss deben tener los mismos colores de figura")

    def test_tematiza_colores_ids_y_tamano(self):
        svg = c.tematizar(self.CAIRO, "f1", self.TABLA)
        self.assertNotIn("rgb(", svg)
        self.assertNotIn("<?xml", svg)
        self.assertNotIn("xlink", svg)
        self.assertNotRegex(re.search(r"<svg\b[^>]*>", svg).group(0), r"\s(width|height)=")
        self.assertIn('style="fill:var(--fim-fig-texto,#1D2B36)"', svg, "el negro de LaTeX pasa a texto")
        self.assertIn("fill:var(--fim-fig-relleno,#EAF0F4);stroke:var(--fim-fig-trazo,#0F2233)", svg)
        self.assertIn("stroke:var(--fim-fig-carga,#B0361A)", svg)
        self.assertIn('fill="none"', svg, "fill=none se conserva")
        self.assertIn('id="fimtk-f1-glyph-0-0"', svg)
        self.assertIn('href="#fimtk-f1-glyph-0-0"', svg)
        self.assertIn("url(#fimtk-f1-clip-1)", svg)
        self.assertEqual(c.revisar_svg(svg, "f1"), [])
        ET.fromstring(svg.split("-->", 1)[1])  # XML bien formado tras la cabecera

    def test_color_fuera_de_paleta_falla(self):
        with self.assertRaisesRegex(ValueError, "fuera de la paleta"):
            c.tematizar(self.CAIRO.replace("69.019608%, 21.176471%, 10.196078%", "50%, 50%, 50%"), "f1", self.TABLA)

    def test_tolera_el_redondeo_de_pdftocairo(self):
        svg = c.tematizar(self.CAIRO.replace("5.882353%, 13.333333%, 20%", "5.880737%, 13.331604%, 19.999695%"),
                          "f1", self.TABLA)
        self.assertIn("stroke:var(--fim-fig-trazo", svg)

    def test_fondo_de_pagina_opaco_se_elimina(self):
        con_fondo = self.CAIRO.replace(
            'viewBox="0 0 100 50">\n',
            'viewBox="0 0 100 50">\n<rect x="0" y="0" width="100" height="50" fill="rgb(100%, 100%, 100%)" fill-opacity="1"/>\n')
        self.assertNotIn("<rect", c.tematizar(con_fondo, "f1", self.TABLA))

    def test_ancho_natural_excesivo(self):
        svg = c.tematizar(self.CAIRO.replace('viewBox="0 0 100 50"', 'viewBox="0 0 400 50"'), "f1", self.TABLA)
        self.assertTrue(any("ancho natural" in e for e in c.revisar_svg(svg, "f1")))


class FuentesTikZ(unittest.TestCase):
    def revisar(self, texto):
        b = proyecto(texto)
        return c.revisar_fuente(b / c.TIKZ / "f1.tex")

    def test_fuente_correcta(self):
        self.assertEqual(self.revisar("\\documentclass[12pt,border=2pt]{standalone}\n\\usepackage{fim}\n"), [])

    def test_reglas_de_legibilidad_y_color(self):
        casos = {
            "sin 12pt": "\\documentclass{standalone}\n\\usepackage{fim}\n",
            "sin fim": "\\documentclass[12pt]{standalone}\n",
            "footnotesize": "\\documentclass[12pt]{standalone}\n\\usepackage{fim}\n\\node[font=\\footnotesize]{x};\n",
            "color fijo": "\\documentclass[12pt]{standalone}\n\\usepackage{fim}\n\\draw[red] (0,0)--(1,0);\n",
            "mezcla": "\\documentclass[12pt]{standalone}\n\\usepackage{fim}\n\\fill[fimcarga!30] (0,0) circle (1);\n",
        }
        for nombre, texto in casos.items():
            with self.subTest(nombre):
                self.assertNotEqual(self.revisar(texto), [], nombre)

    def test_los_comentarios_no_cuentan(self):
        self.assertEqual(self.revisar("\\documentclass[12pt]{standalone}\n\\usepackage{fim}\n% \\small red\n"), [])


class RepositorioTikZ(unittest.TestCase):
    def test_svg_versionados_coherentes_con_sus_fuentes(self):
        """Lo mismo que «compilar_tikz.py --comprobar» en la CI (sin LaTeX)."""
        self.assertEqual(c.comprobar(RAIZ), [])


class BibliotecaSimbolos(unittest.TestCase):
    RUTA = RAIZ / "_extensions/fim/figuras/simbolos.svg"
    ESPERADOS = {
        "fim-s-empotramiento", "fim-s-articulacion", "fim-s-deslizante", "fim-s-carga-puntual",
        "fim-s-reaccion", "fim-s-momento", "fim-s-hacia-lector", "fim-s-hacia-dentro",
        "fim-s-ejes-seccion", "fim-s-ejes-2d", "fim-s-ejes-locales", "fim-s-galga",
        "fim-m-carga", "fim-m-reaccion", "fim-m-esfuerzo", "fim-m-desplazamiento", "fim-m-eje",
        "fim-m-cota", "fim-m-trazo", "fim-p-carga-distribuida",
        "fim-p-rayado-esfuerzo", "fim-s-signo-mas", "fim-s-signo-menos", "fim-s-angulo-recto",
    }
    ESPERADOS = ESPERADOS | {"fim-s-muelle-giro"}  # E04: rigidez a torsión k_φ

    def test_xml_ids_y_colores(self):
        texto = self.RUTA.read_text(encoding="utf-8")
        raiz = ET.fromstring(texto)
        self.assertEqual(raiz.get("aria-hidden"), "true")
        ids = {e.get("id") for e in raiz.iter() if e.get("id")}
        self.assertEqual(ids, self.ESPERADOS)
        # Sin colores escritos a mano: solo none, currentColor y tokens --fim-fig-*.
        for e in raiz.iter():
            for prop in ("fill", "stroke"):
                v = e.get(prop)
                if v is not None:
                    self.assertIn(v, {"none", "currentColor"}, f"{e.get('id') or e.tag}: {prop}={v}")
        for token in set(re.findall(r"var\((--[\w-]+)", texto)):
            for tema in ("fim-claro.scss", "fim-oscuro.scss"):
                self.assertIn(f"{token}:", (RAIZ / "assets/css" / tema).read_text(encoding="utf-8"),
                              f"{token} no está en {tema}")
        self.assertNotIn("<?xml", texto, "se inserta tal cual en el HTML")

    def test_textos_de_los_simbolos_legibles(self):
        """Los rótulos internos (ejes) usan el mismo mínimo de 18 unidades."""
        raiz = ET.fromstring(self.RUTA.read_text(encoding="utf-8"))
        for e in raiz.iter():
            if e.get("font-size"):
                self.assertGreaterEqual(float(e.get("font-size")), 18, e.get("font-size"))

    def test_la_pagina_de_pruebas_usa_solo_simbolos_existentes(self):
        qmd = (RAIZ / "pruebas/componentes.qmd").read_text(encoding="utf-8")
        usados = set(re.findall(r"#(fim-[smp]-[\w-]+)", qmd))
        self.assertTrue(usados)
        self.assertEqual(usados - self.ESPERADOS, set())


DATOS_PRUEBA = json.dumps({"e01": {"eps_a_me": 500.26, "neg": -3, "texto": "no", "ok": True, "anidado": {"x": 2}},
                           "lista": [1, 2.5]})

SVG_OK = """```{=html}
<svg class="fim-fig" id="fprueba" viewBox="0 0 400 200"%s>
<title>Título</title><desc>Descripción completa.</desc>
<use href="#fim-s-empotramiento" class="fim-fig-apoyo" transform="translate(50,100)"/>
%s
</svg>
```"""


@unittest.skipUnless(QUARTO, "quarto no disponible")
class ContratoFiguras(unittest.TestCase):
    CASOS = {
        "sin title": SVG_OK.replace("<title>Título</title>", "") % ("", ""),
        "sin desc": SVG_OK.replace("<desc>Descripción completa.</desc>", "") % ("", ""),
        "desc vacía": SVG_OK.replace("Descripción completa.", "  ") % ("", ""),
        "viewBox demasiado ancho": SVG_OK.replace("0 0 400 200", "0 0 800 200") % ("", ""),
        "sin viewBox": SVG_OK.replace(' viewBox="0 0 400 200"', "") % ("", ""),
        "width fijo": SVG_OK % (' width="400"', ""),
        "color hexadecimal": SVG_OK % ("", '<path fill="#ff0000" d="M0 0"/>'),
        "color en estilo": SVG_OK % ("", '<path style="stroke: #ff0000" d="M0 0"/>'),
        "color rgb": SVG_OK % ("", '<path fill="rgb(1,2,3)" d="M0 0"/>'),
        "niveles sin técnica": SVG_OK % (' data-niveles="conceptual"', ""),
        "niveles desconocidos": SVG_OK % (' data-niveles="ambas"', '<g class="fim-fig-tecnica"/>'),
        "datos inexistentes": SVG_OK % (' data-fim-datos="prueba no.existe"', ""),
        "datos mal escritos": SVG_OK % (' data-fim-datos="prueba"', ""),
        "JSON inexistente": SVG_OK % (' data-fim-datos="nada e01"', ""),
        "interactivo sin módulo": SVG_OK % (' data-fim-interactivo="no-existe"', ""),
        "tikz sin desc": '{{< tikz muestra titulo="T" >}}',
        "tikz inexistente": '{{< tikz no-existe titulo="T" desc="D" >}}',
    }

    def test_cada_figura_mal_formada_hace_fallar_el_render(self):
        extra = {"assets/figures/tikz/muestra.svg": '<svg viewBox="0 0 100 50"><path d="M0 0"/></svg>',
                 "data/referencia/prueba.json": DATOS_PRUEBA}
        for nombre, cuerpo in self.CASOS.items():
            with self.subTest(nombre):
                codigo, salida = render_minimo(cuerpo, extra=extra)
                self.assertNotEqual(codigo, 0, f"«{nombre}» debería fallar:\n{salida[-800:]}")
                self.assertRegex(salida, r"ERROR (figura|tikz):", f"«{nombre}» falla por otra causa:\n{salida[-800:]}")

    def test_figura_correcta_accesible_con_simbolos_y_js(self):
        import shutil
        import subprocess
        cuerpo = ("::: {#fig-a}\n" + SVG_OK % (' data-niveles="conceptual"',
                                               '<g class="fim-fig-tecnica"><path class="fim-fig-cota" '
                                               'style="stroke:var(--fim-fig-cota,#4a5c69)" d="M0 0"/></g>')
                  + "\n\nPie.\n:::\n\n::: {#fig-b}\n{{< tikz muestra titulo=\"T < 2\" desc=\"D\" >}}\n\nPie B.\n:::\n")
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            shutil.copytree(RAIZ / "_extensions", tmp / "_extensions")
            (tmp / "data").mkdir()
            shutil.copy(RAIZ / "data" / "fotos.yml", tmp / "data" / "fotos.yml")
            (tmp / "assets/figures/tikz").mkdir(parents=True)
            (tmp / "assets/figures/tikz/muestra.svg").write_text(
                '<!-- c -->\n<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 150 50"><path d="M0 0"/></svg>\n',
                encoding="utf-8")
            (tmp / "_quarto.yml").write_text("project:\n  type: default\nfilters:\n  - fim\n", encoding="utf-8")
            (tmp / "doc.qmd").write_text(f"---\ntitle: prueba\nlang: es\n---\n\n{cuerpo}\n", encoding="utf-8")
            r = subprocess.run([QUARTO, "render", "doc.qmd"], cwd=tmp, capture_output=True, text=True, timeout=180)
            self.assertEqual(r.returncode, 0, (r.stdout + r.stderr)[-1500:])
            html = (tmp / "doc.html").read_text(encoding="utf-8")
        self.assertIn('role="img"', html)
        self.assertIn('aria-labelledby="fprueba-titulo fprueba-desc"', html)
        self.assertIn('<title id="fprueba-titulo">', html)
        self.assertEqual(html.count('class="fim-fig-simbolos"'), 1, "la biblioteca se inserta una sola vez")
        self.assertIn("assets/js/figuras.js", html)
        self.assertIn('id="fimtk-muestra"', html)
        self.assertIn('style="max-width:270px"', html, "1,8 px por punto TeX")
        self.assertIn(">T &lt; 2</title>", html, "el título se escapa")
        self.assertEqual(len(re.findall(r"Figura&nbsp;\d", html)), 2, "Quarto numera las dos figuras")

    def test_datos_de_referencia_e_interactivo(self):
        cuerpo = SVG_OK % (' data-fim-datos="prueba e01; prueba lista" data-fim-interactivo="demo"',
                           '<text><tspan>{{< num prueba e01.eps_a_me dec=1 >}}</tspan> με '
                           '<tspan>{{< num prueba e01.neg dec=0 unidad=MPa >}}</tspan></text>')
        with tempfile.TemporaryDirectory() as tmp:
            import shutil
            import subprocess
            tmp = Path(tmp)
            shutil.copytree(RAIZ / "_extensions", tmp / "_extensions")
            (tmp / "data/referencia").mkdir(parents=True)
            shutil.copy(RAIZ / "data" / "fotos.yml", tmp / "data" / "fotos.yml")
            (tmp / "data/referencia/prueba.json").write_text(DATOS_PRUEBA, encoding="utf-8")
            (tmp / "assets/js").mkdir(parents=True)
            (tmp / "assets/js/demo.js").write_text("// demo\n", encoding="utf-8")
            (tmp / "_quarto.yml").write_text("project:\n  type: default\nfilters:\n  - fim\n", encoding="utf-8")
            (tmp / "doc.qmd").write_text(f"---\ntitle: prueba\n---\n\n{cuerpo}\n", encoding="utf-8")
            r = subprocess.run([QUARTO, "render", "doc.qmd"], cwd=tmp, capture_output=True, text=True, timeout=180)
            self.assertEqual(r.returncode, 0, (r.stdout + r.stderr)[-1500:])
            html = (tmp / "doc.html").read_text(encoding="utf-8")
        import html as h
        m = re.search(r'data-fim-valores="([^"]*)"', html)
        self.assertIsNotNone(m, "faltan los valores inyectados")
        valores = json.loads(h.unescape(m.group(1)))
        self.assertEqual(valores, {"e01.eps_a_me": 500.26, "e01.neg": -3.0, "e01.anidado.x": 2.0,
                                   "lista.1": 1.0, "lista.2": 2.5}, "solo números, con rutas y listas desde 1")
        self.assertIn("<tspan>500,3</tspan>", html, "num dentro del SVG: coma decimal")
        self.assertRegex(html, r"<tspan>−3(&nbsp;|\u00a0)MPa</tspan>", "signo menos tipográfico y unidad")
        self.assertIn("assets/js/demo.js", html)

    def test_sin_simbolos_ni_niveles_no_se_inserta_nada(self):
        cuerpo = SVG_OK.replace('<use href="#fim-s-empotramiento" class="fim-fig-apoyo" transform="translate(50,100)"/>',
                                "") % ("", "")
        codigo, salida = render_minimo(cuerpo)
        self.assertEqual(codigo, 0, salida[-800:])


if __name__ == "__main__":
    unittest.main()
