"""Plantilla del informe progresivo E00–E05 (proyecto/plantilla-informe.qmd).

Comprueba su estructura, que respeta las decisiones del profesor (E00 simbólico
con tareas en F02, E00–E05 en grupo, sin resultados), que no
se publica en el libro y que renderiza por sí sola, fuera del proyecto.
"""

from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest

RAIZ = Path(__file__).resolve().parents[1]
PLANTILLA = RAIZ / "proyecto" / "plantilla-informe.qmd"


class PlantillaInformeTests(unittest.TestCase):
    texto = PLANTILLA.read_text(encoding="utf-8")

    def test_apartados_e00_a_e05_y_secciones_comunes(self):
        for e in ("E00", "E01", "E02", "E03", "E04", "E05"):
            self.assertRegex(self.texto, rf"(?m)^# {e} · ", f"falta el apartado {e}")
        for s in ("Identificación y objetivos", "Convenios, unidades y clases de dato",
                  "Cuaderno de seguimiento", "Verificaciones", "Conclusiones", "Bibliografía", "Anexos"):
            self.assertIn(f"# {s}", self.texto)

    def test_decisiones_del_profesor(self):
        self.assertIn("Secuencia de modelos docentes idealizados", self.texto)   # aviso fijo
        self.assertRegex(self.texto, r"E00–E05 se elaboran y se defienden en grupo")  # 2026-12-03
        self.assertNotRegex(self.texto, r"(?i)individual")
        self.assertIn("| Integrantes |", self.texto)
        self.assertRegex(self.texto, r"se resuelven en F02")                    # E00 simbólico
        # El alumnado lee la plantilla: sin referencias internas (2026-12-03),
        # pero con el contenido de los convenios (clases de dato, signos y ejes).
        self.assertNotRegex(self.texto, r"\bADR-\d{3}\b|§\s*\d")
        for convenio in ("| HIP | Hipótesis docente |", "M positivo si tracciona la fibra",
                         "$X_{2D} = -z$, $Y_{2D} = y$", "ȳ = x̄ girado +90°"):
            self.assertIn(convenio, self.texto)

    def test_sin_resultados_ni_codigo_ejecutado(self):
        self.assertRegex(self.texto, r"(?m)^  eval: false$")
        # Ningún bloque Julia trae código resuelto: solo comentarios y opciones.
        for bloque in re.findall(r"```\{julia\}\n(.*?)```", self.texto, re.S):
            lineas = [l for l in bloque.splitlines() if l.strip() and not l.lstrip().startswith("#")]
            self.assertEqual(lineas, [], "la plantilla no debe incluir soluciones")

    def test_no_se_publica_en_el_libro(self):
        quarto = (RAIZ / "_quarto.yml").read_text(encoding="utf-8")
        self.assertIn('"!proyecto/"', quarto)

    # Se comprueba que la plantilla renderiza por sí sola (YAML, Markdown, tablas,
    # avisos) sin depender del motor de Julia de Quarto, que en una carpeta sin
    # proyecto falla por causas ajenas a la plantilla. Para ello los bloques
    # {julia} se copian como código no ejecutable; la plantilla entregada sigue
    # siendo ejecutable para el alumnado.
    @unittest.skipUnless(shutil.which("quarto"), "Quarto no está instalado")
    def test_renderiza_por_si_sola_en_html(self):
        with tempfile.TemporaryDirectory() as d:
            destino = Path(d) / "informe.qmd"
            destino.write_text(self.texto.replace("```{julia}", "```julia"), encoding="utf-8")
            r = subprocess.run(["quarto", "render", str(destino), "--to", "html"],
                               capture_output=True, text=True, cwd=d)
            self.assertEqual(r.returncode, 0, r.stderr[-800:])
            self.assertNotIn("WARNING", r.stderr)
            self.assertTrue((Path(d) / "informe.html").exists())


if __name__ == "__main__":
    unittest.main()
