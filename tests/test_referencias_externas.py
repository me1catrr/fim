"""Procedencia de las referencias externas de CALFEM (data/externos/calfem/).

Test de INFRAESTRUCTURA: no ejecuta CALFEM ni comprueba resultados
científicos (eso lo hace el test de FIM.jl con estos datos). Comprueba que
los JSON declaran versión, licencia, fuentes y clase de dato, que se
generaron con la versión actual del script y que no filtran rutas locales.
"""

from pathlib import Path
import hashlib
import json
import re
import sys
import unittest

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / "scripts" / "referencias_externas"))
import calfem_b07_b24 as gen  # noqa: E402  (no importa CALFEM al cargarse)

DIR = RAIZ / "data" / "externos" / "calfem"


def cargar(nombre):
    return json.loads((DIR / nombre).read_text(encoding="utf-8"))


class ReferenciasCalfemTests(unittest.TestCase):
    def test_metadatos_de_procedencia(self):
        for nombre, bench in (("b07.json", "B-07"), ("b24.json", "B-24")):
            m = cargar(nombre)["metadatos"]
            self.assertEqual(m["benchmark"], bench)
            self.assertEqual(m["clase_dato"], "Resultado numérico (implementación externa)")
            ext = m["implementacion_externa"]
            self.assertEqual(ext["paquete"], "calfem-python")
            self.assertEqual(ext["version"], "3.6.16")
            self.assertEqual(ext["commit"], gen.COMMIT_CALFEM)
            self.assertEqual(ext["licencia"], "MIT")
            self.assertEqual(ext["copyright"], "Copyright (c) 2018-2026 Division of Structural Mechanics")
            self.assertEqual(m["entorno"]["calfem_python"], "3.6.16")
            self.assertTrue(m["entorno"]["python"].startswith("3.11."), m["entorno"]["python"])
            self.assertRegex(m["fecha"], r"^\d{4}-\d{2}-\d{2}$")
            self.assertIn("convenio", m)
            self.assertIn("unidades", m)

    def test_generados_con_la_version_actual_del_script(self):
        huella = "sha256:" + hashlib.sha256((RAIZ / m_generador()).read_bytes()).hexdigest()
        for nombre in ("b07.json", "b24.json"):
            self.assertEqual(cargar(nombre)["metadatos"]["huella_generador"], huella,
                             f"{nombre}: regenérelo con `generar` tras cambiar el script")

    def test_fuentes_y_contraste_con_el_ejemplo_oficial(self):
        m = cargar("b07.json")["metadatos"]
        self.assertEqual({k: v["sha256"] for k, v in m["fuentes"].items()}, gen.FUENTES)
        for caso in ("exs_bar2", "exs_beam2"):
            c = m["contraste_con_ejemplo_oficial"][caso]
            self.assertLessEqual(c["ejemplo_ejecutado"]["max_dif_relativa"], gen.RTOL_REPRODUCIBILIDAD)
            self.assertTrue(c["salidas_publicadas"]["bloques"])

    def test_convenios_comprobados(self):
        for nombre in ("b07.json", "b24.json"):
            comp = cargar(nombre)["metadatos"]["comprobacion_convenios"]
            self.assertGreaterEqual(len(comp), 7)
            self.assertTrue(all(c["superada"] for c in comp))

    def test_b24_usa_los_datos_de_adr012(self):
        for caso in cargar("b24.json")["casos"].values():
            self.assertEqual(caso["modelo"]["datos"],
                             {"L": 2.8, "alpha_grados": 25.0, "E": 210e9, "A": 4e-3, "I": 2e-5, "P": 1200.0, "n": 4})

    def test_sin_rutas_locales(self):
        for nombre in ("b07.json", "b24.json"):
            texto = (DIR / nombre).read_text(encoding="utf-8")
            self.assertIsNone(re.search(r"/Users/|/home/|/private/|/tmp/|[A-Z]:\\\\", texto), nombre)


def m_generador():
    return cargar("b07.json")["metadatos"]["generador"]


if __name__ == "__main__":
    unittest.main()
