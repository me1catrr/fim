"""Prueba el fichero de ejemplo que muestra la página de componentes."""

from pathlib import Path
import importlib.util
import unittest

RUTA = Path(__file__).resolve().parents[1] / "pruebas" / "fixtures" / "ejemplo_codigo.py"


class EjemploCodigoTests(unittest.TestCase):
    def test_flecha_voladizo(self):
        spec = importlib.util.spec_from_file_location("ejemplo_codigo", RUTA)
        modulo = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(modulo)
        # P = 1 kN, L = 2 m, E = 210 GPa, I = 1e-5 m⁴ → 8000/(6,3e6) m
        self.assertAlmostEqual(modulo.flecha_voladizo(1e3, 2.0, 210e9, 1e-5), 8e3 / 6.3e6, places=12)


if __name__ == "__main__":
    unittest.main()
