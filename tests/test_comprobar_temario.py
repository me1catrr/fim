"""Pruebas de infraestructura del validador de temario (240 min y 30 h)."""

import copy
from pathlib import Path
import sys
import tomllib
import unittest

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / "scripts"))
from comprobar_temario import comprobar  # noqa: E402


def temario():
    with (RAIZ / "temario.toml").open("rb") as f:
        return tomllib.load(f)


class ComprobarTemarioTests(unittest.TestCase):
    def test_temario_real_correcto(self):
        self.assertEqual(comprobar(temario()), [])

    def test_sesion_que_no_suma_240(self):
        d = copy.deepcopy(temario())
        d["unidad"][1]["sesion"][1]["minutos"] -= 1
        self.assertTrue(any("239" in e for e in comprobar(d)))

    def test_dos_descansos_y_tipo_desconocido(self):
        d = copy.deepcopy(temario())
        d["unidad"][2]["sesion"][0]["tipo"] = "descanso"
        d["unidad"][3]["sesion"][0]["tipo"] = "charla"
        errores = comprobar(d)
        self.assertTrue(any("exactamente un descanso" in e for e in errores))
        self.assertTrue(any("desconocido" in e for e in errores))

    def test_reparto_de_despues_debe_sumar_lo_declarado(self):
        d = copy.deepcopy(temario())
        f02 = d["unidad"][2]
        self.assertIn("despues", f02)
        f02["despues"][0]["minutos"] -= 5
        self.assertTrue(any("reparto" in e for e in comprobar(d)))

    def test_e00_conserva_su_trazabilidad_en_f02(self):
        f02 = temario()["unidad"][2]
        self.assertTrue(any(a.get("ejercicio") == "E00" for a in f02.get("despues", [])))

    def test_carga_autonoma_distinta_de_30_h(self):
        d = copy.deepcopy(temario())
        d["unidad"][5]["despues_minutos"] -= 60
        self.assertTrue(any("29 h" in e for e in comprobar(d)))

    def test_falta_una_unidad_y_grupo_mal_asignado(self):
        d = copy.deepcopy(temario())
        del d["unidad"][3]
        d["unidad"][1]["grupo"] = False
        errores = comprobar(d)
        self.assertTrue(any("deben ser" in e and "F03" in e for e in errores))
        self.assertTrue(any("en grupo" in e and "F01" in e for e in errores))

    def test_f00_sin_sesion_presencial(self):
        d = copy.deepcopy(temario())
        d["unidad"][0]["sesion"] = [{"tipo": "docencia", "minutos": 240}]
        self.assertTrue(any("F00" in e for e in comprobar(d)))


if __name__ == "__main__":
    unittest.main()
