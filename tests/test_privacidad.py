"""Pruebas de infraestructura: el repositorio no versiona material privado.

Las fotografías propias de La Africana (FOT-xx) pueden publicarse en el sitio,
pero nunca deben estar en el repositorio (ni originales de privado/ ni
derivados de assets/fotos-privadas/). Ver planificacion/fuentes-historia-datos.md,
parte E.
"""

from pathlib import Path
import subprocess
import unittest

RAIZ = Path(__file__).resolve().parents[1]
PROHIBIDAS = ("privado/", "assets/fotos-privadas/")


def ficheros_versionados():
    resultado = subprocess.run(
        ["git", "ls-files", "-z"],
        cwd=RAIZ,
        capture_output=True,
        check=False,
    )
    if resultado.returncode != 0:
        return None
    return [r for r in resultado.stdout.decode("utf-8").split("\0") if r]


class PrivacidadRepositorioTests(unittest.TestCase):
    def setUp(self):
        self.ficheros = ficheros_versionados()
        if self.ficheros is None:
            self.skipTest("no es un repositorio Git")

    def test_sin_material_privado_versionado(self):
        versionados = [
            f for f in self.ficheros if f.startswith(PROHIBIDAS)
        ]
        self.assertEqual(versionados, [])

    def test_carpetas_privadas_ignoradas(self):
        for carpeta in PROHIBIDAS:
            ruta = f"{carpeta}prueba.jpg"
            resultado = subprocess.run(
                ["git", "check-ignore", "-q", "--no-index", ruta],
                cwd=RAIZ,
                check=False,
            )
            self.assertEqual(resultado.returncode, 0, f"{carpeta} no está ignorada")


if __name__ == "__main__":
    unittest.main()
