"""Pruebas de la portada (index.qmd) y del shortcode estado.lua."""

import math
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
    def test_estado_y_enlace_solo_si_el_capitulo_esta_en_el_libro(self):
        import shutil
        import subprocess
        import tempfile
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            shutil.copytree(RAIZ / "_extensions", tmp / "_extensions")
            (tmp / "data").mkdir()
            shutil.copy(RAIZ / "data" / "fotos.yml", tmp / "data" / "fotos.yml")
            for cap in ("f00-suelto", "f01-prueba", "f02-plana"):  # F00 existe, pero NO está en book.chapters
                (tmp / "chapters" / cap).mkdir(parents=True)
                (tmp / "chapters" / cap / "index.qmd").write_text(f"---\ntitle: {cap}\n---\n\nx\n", encoding="utf-8")
            (tmp / "_quarto.yml").write_text(
                "project:\n  type: book\nbook:\n  title: t\n  chapters:\n    - index.qmd\n"
                '    - part: "Parte"\n      chapters:\n        - chapters/f01-prueba/index.qmd\n'
                '    - href: chapters/f02-plana/index.qmd\n      text: "Sesión 2 · Plana"\n'
                "filters:\n  - fim\n", encoding="utf-8")
            versiones = (VERSIONES + '  F00:\n    version: "0.1"\n    estado: borrador-ia\n'
                         '  F02:\n    version: "0.1"\n    estado: borrador-ia\n')
            (tmp / "index.qmd").write_text(f"---\ntitle: p\n{versiones}---\n\n[{{{{< estado F00 >}}}}]\n\n"
                                           "[{{< estado F01 >}}]\n\n[{{< estado F02 >}}]\n\n[{{< estado F03 >}}]\n",
                                           encoding="utf-8")
            r = subprocess.run([QUARTO, "render"], cwd=tmp, capture_output=True, text=True, timeout=240)
            self.assertEqual(r.returncode, 0, (r.stdout + r.stderr)[-1500:])
            html = (tmp / "_book/index.html").read_text(encoding="utf-8")
            enlaces = re.findall(r'<a href="([^"]+)" class="fim-chip fim-chip-enlace">Abrir (F0\d)', html)
            self.assertEqual([e[1] for e in enlaces], ["F01", "F02"],
                             "F00 tiene fichero pero no está en el libro; F02 entra con `href:`/`text:`")
            destino = (tmp / "_book" / enlaces[0][0]).resolve()
            if destino.is_dir():
                destino = destino / "index.html"
            self.assertTrue(destino.is_file(), f"el enlace funciona en el libro publicado: {destino}")
        self.assertRegex(html, r'data-estado="revision-cientifica"[^>]*>En revisión científica · v0\.2<')
        self.assertRegex(html, r'data-estado="preparacion"[^>]*>En preparación<')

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


def capitulos_del_libro():
    """[(ruta, rótulo o None)] de book.chapters en _quarto.yml (sin PyYAML).

    Lista plana (decisión del profesor, 2026-12-03): rutas sueltas o entradas
    `href:` con su `text:`. Las partes (`part:`) se devuelven como (None, parte)
    para que el test pueda rechazarlas.
    """
    texto = (RAIZ / "_quarto.yml").read_text(encoding="utf-8")
    bloque = texto[texto.index("  chapters:"):texto.index("  search:")]
    lista = []
    for linea in bloque.splitlines():
        if linea.strip().startswith("#"):
            continue
        m = re.match(r'\s*- part:\s*"?([^"]+)"?\s*$', linea)
        if m:
            lista.append((None, m.group(1)))
            continue
        m = re.match(r"\s*- (?:href:\s*)?(\S+\.qmd)\s*$", linea)
        if m:
            lista.append((m.group(1), None))
            continue
        m = re.match(r'\s+text:\s*"([^"]+)"\s*$', linea)
        if m and lista and lista[-1][1] is None:
            lista[-1] = (lista[-1][0], m.group(1))
    return lista


def titulo(ruta):
    cabecera = (RAIZ / ruta).read_text(encoding="utf-8").split("---")[1]
    return re.search(r'(?m)^title:\s*"([^"]+)"', cabecera).group(1)


class Navegacion(unittest.TestCase):
    def test_lista_plana_sin_partes(self):
        lista = capitulos_del_libro()
        self.assertEqual(lista[0], ("index.qmd", None), "empieza por la presentación")
        self.assertFalse([p for r, p in lista if r is None], "sin `part:` (decisión del 2026-12-03)")
        otras = [(r, t) for r, t in lista[1:] if not r.startswith("chapters/")]
        self.assertEqual(otras, [("references.qmd", "Bibliografía")], "solo la bibliografía, además de las sesiones")
        self.assertEqual(lista[-1], ("references.qmd", "Bibliografía"), "la bibliografía va al final")
        self.assertTrue((RAIZ / "references.qmd").is_file())

    def test_rotulo_sesion_n_y_titulo_f0n(self):
        capitulos = [(r, t) for r, t in capitulos_del_libro() if r and r.startswith("chapters/")]
        self.assertTrue(capitulos)
        uids = [re.match(r"chapters/(f0\d)-", r).group(1).upper() for r, _ in capitulos]
        self.assertEqual(uids, sorted(uids), "en el orden F00, F01, …")
        for (ruta, rotulo), uid in zip(capitulos, uids):
            with self.subTest(uid):
                self.assertTrue((RAIZ / ruta).is_file(), f"{ruta} no existe")
                m = re.fullmatch(rf"{uid} · (.+)", titulo(ruta))
                self.assertIsNotNone(m, f"el título de la página sigue siendo «{uid} · …»")
                self.assertEqual(rotulo, f"Sesión {int(uid[1:])} · {m.group(1)}",
                                 "la barra lateral dice «Sesión N · tema» con el tema del título")

    def test_cada_capitulo_con_pagina_esta_en_el_libro(self):
        rutas = [r for r, _ in capitulos_del_libro()]
        for indice in sorted((RAIZ / "chapters").glob("f0*/index.qmd")):
            ruta = str(indice.relative_to(RAIZ))
            self.assertEqual(rutas.count(ruta), 1, f"{ruta} debe estar una vez en book.chapters")

    def test_enlaces_abrir_del_libro_publicado(self):
        indice = RAIZ / "_book" / "index.html"
        if not indice.is_file():
            self.skipTest("sin _book/: ejecuta quarto render")
        html = indice.read_text(encoding="utf-8")
        en_libro = {re.match(r"chapters/(f0\d)-", r).group(1).upper() for r, _ in capitulos_del_libro()
                    if r and r.startswith("chapters/")}
        enlaces = re.findall(r'<a href="([^"]+)" class="fim-chip fim-chip-enlace">Abrir (F0\d)', html)
        self.assertEqual({e[1] for e in enlaces}, en_libro, "un enlace por capítulo del libro, y solo esos")
        for href, _ in enlaces:
            destino = (indice.parent / href).resolve()
            if destino.is_dir():
                destino = destino / "index.html"
            self.assertTrue(destino.is_file(), f"{href} no existe en _book/")


class TemarioEnPortada(unittest.TestCase):
    def test_index_no_teclea_dedicaciones(self):
        texto = (RAIZ / "index.qmd").read_text(encoding="utf-8")
        sin_shortcodes = re.sub(r"\{\{<[^>]*>\}\}", "", texto)
        self.assertNotRegex(sin_shortcodes, r"\d+\s*(h|min)\b[^\n]{0,20}(antes|después|autónomas|presenciales)")
        palabras = r"\b(un|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|veinte|treinta|cincuenta)\b"
        self.assertNotRegex(sin_shortcodes.lower(), palabras + r"\s+(sesiones|horas|minutos|h)\b",
                            "duraciones escritas en palabras: deben salir de temario.toml")
        self.assertNotRegex(sin_shortcodes, r"\(en grupo\)|· (individual|en grupo)\]", "la modalidad sale de temario.toml")
        for k in range(6):
            self.assertIn(f"{{{{< temario F0{k} modalidad >}}}}", texto)
        for k in range(0, 6):
            self.assertIn(f"{{{{< temario F0{k} dedicacion >}}}}", texto)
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


def svg_portada(id_):
    texto = (RAIZ / "index.qmd").read_text(encoding="utf-8")
    i = texto.index(f'id="{id_}"')
    return texto[i:texto.index("</svg>", i)]


W_F = 5.76 / 1.71  # especificación §4: apertura y focal (DOC-OP, LS-3/EuroTrough)


def angulo_borde(w, f):
    """φ_r con tan(φ_r/2) = W/(4f), en grados."""
    return math.degrees(2 * math.atan(w / (4 * f)))


def num(xs):
    return [float(x) for x in xs]


class GeometriaYOptica(unittest.TestCase):
    """Comprobación independiente de la anatomía del colector (petición del profesor).

    Se leen las coordenadas del SVG de index.qmd y se verifica, sin usar el
    script que las generó: que la Bézier cuadrática es una parábola de eje
    vertical, dónde está su foco, que el receptor está en él y que cada rayo
    vertical, reflejado con la ley de reflexión respecto a la normal, pasa por
    el foco. También los apoyos, los brazos y los convenios de ADR-012.
    """

    @classmethod
    def setUpClass(cls):
        cls.svg = svg_portada("portada-colector")
        m = re.search(r'd="M([\d.]+),([\d.]+) Q([\d.]+),([\d.]+) ([\d.]+),([\d.]+)"', cls.svg)
        x0, y0, x1, y1, x2, y2 = num(m.groups())
        cls.bezier = (x0, y0, x1, y1, x2, y2)
        cls.cx = x1
        cls.vy = (y0 + y1) / 2                      # B(½) = ¼P0 + ½P1 + ¼P2 con y0 = y2
        cls.k = (cls.vy - y0) / ((x2 - x0) / 2) ** 2  # y = vy − k (x − cx)²
        cls.foco = (cls.cx, cls.vy - 1 / (4 * cls.k))

    def y(self, x):
        return self.vy - self.k * (x - self.cx) ** 2

    def test_bezier_es_parabola_de_eje_vertical(self):
        x0, y0, x1, y1, x2, y2 = self.bezier
        self.assertAlmostEqual(x1, (x0 + x2) / 2, places=6, msg="el punto de control está en el eje")
        self.assertAlmostEqual(y0, y2, places=6, msg="simétrica")
        for t in (0.1, 0.25, 0.4, 0.5, 0.7, 0.9):  # la curva de Bézier coincide con y(x)
            bx = (1 - t) ** 2 * x0 + 2 * t * (1 - t) * x1 + t * t * x2
            by = (1 - t) ** 2 * y0 + 2 * t * (1 - t) * y1 + t * t * y2
            self.assertAlmostEqual(by, self.y(bx), places=6)

    def test_receptor_en_el_foco(self):
        m = re.search(r'<circle class="fim-fig-cuerpo" cx="([\d.]+)" cy="([\d.]+)" r="7"/>', self.svg)
        cx, cy = num(m.groups())
        self.assertLess(math.dist((cx, cy), self.foco), 0.15, f"receptor {cx, cy} y foco {self.foco}")

    def reflejar(self, x):
        """Rayo vertical hacia abajo (0, 1) reflejado en (x, y(x)) con r = d − 2(d·n)n."""
        nx, ny = 2 * self.k * (x - self.cx), 1.0       # ∇[y − vy + k(x − cx)²]
        nn = math.hypot(nx, ny)
        nx, ny = nx / nn, ny / nn
        dn = ny                                         # d·n con d = (0, 1)
        return (0 - 2 * dn * nx, 1 - 2 * dn * ny)

    def test_ley_de_reflexion_lleva_cada_rayo_al_foco(self):
        for x in [self.cx + s * d for s in (-1, 1) for d in (10, 40, 75, 110, 149)]:
            r = self.reflejar(x)
            h = (x, self.y(x))
            hacia_foco = (self.foco[0] - h[0], self.foco[1] - h[1])
            cruz = r[0] * hacia_foco[1] - r[1] * hacia_foco[0]
            self.assertAlmostEqual(cruz / math.hypot(*hacia_foco), 0, places=9, msg=f"x = {x}")
            self.assertGreater(r[0] * hacia_foco[0] + r[1] * hacia_foco[1], 0, "hacia el foco, no al revés")

    def test_rayos_dibujados(self):
        rayos = re.findall(r'class="fim-fig-guia" d="M([\d.]+),([\d.]+) V([\d.]+) L([\d.]+),([\d.]+)"', self.svg)
        self.assertEqual(len(rayos), 2)
        for x, _, yh, fx, fy in (num(r) for r in rayos):
            self.assertAlmostEqual(yh, self.y(x), delta=0.06, msg="el rayo toca el espejo")
            self.assertLess(math.dist((fx, fy), self.foco), 0.06, "el rayo reflejado termina en el foco")
            r = self.reflejar(x)
            seg = (fx - x, fy - yh)
            self.assertAlmostEqual((r[0] * seg[1] - r[1] * seg[0]) / math.hypot(*seg), 0, places=3)

    def test_apoyos_brazos_y_postes(self):
        apoyos = [num(a) for a in re.findall(r'<circle class="fim-fig-punto" cx="([\d.]+)" cy="([\d.]+)" r="4"/>', self.svg)]
        self.assertEqual(len(apoyos), 4)
        for x, yy in apoyos:
            self.assertAlmostEqual(yy, self.y(x), delta=0.06, msg="apoyo sobre el espejo")
        tubo = num(re.search(r'<circle class="fim-fig-cuerpo" cx="([\d.]+)" cy="([\d.]+)" r="14"/>', self.svg).groups())
        self.assertGreater(tubo[1], self.vy, "el tubo de torsión está detrás (debajo) del vértice")
        brazos = [num(b) for b in re.findall(r'style="stroke-width:4" d="M([\d.]+),([\d.]+) L([\d.]+),([\d.]+)"', self.svg)]
        self.assertEqual(len(brazos), 2)
        exteriores = sorted(apoyos)[0], sorted(apoyos)[-1]
        for b in brazos:
            self.assertEqual((b[0], b[1]), tuple(tubo), "el brazo sale del tubo")
            self.assertTrue(any(math.dist((b[2], b[3]), a) < 0.06 for a in exteriores), "y llega a un apoyo exterior")

    def test_convenios_adr_012(self):
        tubo = re.search(r'<circle class="fim-fig-cuerpo" cx="([\d.]+)" cy="([\d.]+)" r="14"/>', self.svg).groups()
        self.assertIn(f'href="#fim-s-ejes-seccion" class="fim-fig-eje" transform="translate({tubo[0]},{tubo[1]})"',
                      self.svg, "y ↑, z ←, x ⊙ (ADR-010/012), con origen en el eje de seguimiento")
        self.assertIn('href="#fim-s-hacia-lector"', self.svg, "eje de seguimiento x hacia el lector")
        arco = re.search(r'class="fim-fig-eje" d="M([\d.]+),([\d.]+) A24,24 0 0 (\d) ([\d.]+),([\d.]+)" marker-end', self.svg)
        self.assertEqual(arco.group(3), "0", "θ positivo alrededor de +x: antihorario en pantalla (barrido 0)")
        self.assertLess(float(arco.group(5)), float(arco.group(2)), "el arco de θ sube: antihorario")
        g = re.search(r'class="fim-fig-carga" d="M([\d.]+),([\d.]+) V([\d.]+)"', self.svg)
        self.assertGreater(float(g.group(3)), float(g.group(2)), "la gravedad apunta hacia abajo (−y)")
        tecnica = self.svg[self.svg.index('class="fim-fig-tecnica"'):]
        for parte in ("fim-s-ejes-seccion", "θ", "fim-fig-carga"):
            self.assertIn(parte, tecnica, f"{parte} solo en la vista técnica")
        self.assertIn('data-niveles="conceptual"', self.svg)

    def test_proporcion_de_la_especificacion(self):
        """W/f y ángulo de borde φ_r como en la especificación §4 (W = 5,76 m, f = 1,71 m)."""
        x0, _, _, _, x2, _ = self.bezier
        w, f = x2 - x0, 1 / (4 * self.k)
        self.assertAlmostEqual(w / f, W_F, delta=0.01 * W_F)
        self.assertAlmostEqual(angulo_borde(w, f), angulo_borde(5.76, 1.71), delta=0.5)

    def test_foco_de_la_vineta_e00(self):
        svg = svg_portada("portada-recorrido")
        m = re.search(r'class="fim-fig-trazo" d="M([\d.]+),([\d.]+) Q([\d.]+),([\d.]+) ([\d.]+),([\d.]+)"', svg)
        x0, y0, x1, y1, x2, _ = num(m.groups())
        vy = (y0 + y1) / 2
        k = (vy - y0) / ((x2 - x0) / 2) ** 2
        foco = (x1, vy - 1 / (4 * k))
        self.assertAlmostEqual((x2 - x0) / (1 / (4 * k)), W_F, delta=0.01 * W_F, msg="E00: W/f de §4")
        self.assertAlmostEqual(angulo_borde(x2 - x0, 1 / (4 * k)), angulo_borde(5.76, 1.71), delta=0.5,
                               msg="E00: ángulo de borde de §4 (≈ 80°)")
        circulos = [num(c) for c in re.findall(r'<circle class="fim-fig-cuerpo" cx="([\d.]+)" cy="([\d.]+)" r="5"/>', svg)]
        self.assertTrue(any(math.dist(c, foco) < 0.15 for c in circulos), f"receptor de E00 en el foco {foco}")


if __name__ == "__main__":
    unittest.main()
