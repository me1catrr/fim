"""Pruebas de las fotografías locales: limpieza JPEG y controles del sitio.

Solo se usan JPEG SINTÉTICOS construidos aquí byte a byte; nunca las fotos
reales de privado/.
"""

import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / "scripts"))
from jpeg_seguro import JPEGNoValido, limpiar, metadatos, orientacion_exif, segmentos, validar  # noqa: E402
from check_site import originales_fotos, revisar_imagenes  # noqa: E402


def segmento(marcador, carga):
    return bytes([0xFF, marcador]) + (len(carga) + 2).to_bytes(2, "big") + carga


def jpeg_sintetico(con_metadatos=True):
    """JPEG estructuralmente válido (no decodificable como imagen real)."""
    partes = [b"\xff\xd8", segmento(0xE0, b"JFIF\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00")]
    if con_metadatos:
        partes += [
            segmento(0xE1, b"Exif\x00\x00" + b"GPS-y-camara" * 4),   # EXIF
            segmento(0xE1, b"http://ns.adobe.com/xap/1.0/\x00<x/>"),  # XMP
            segmento(0xE2, b"ICC_PROFILE\x00" + b"\x00" * 8),          # ICC
            segmento(0xED, b"Photoshop 3.0\x00IPTC"),                  # IPTC
            segmento(0xFE, b"comentario con autor"),                   # COM
        ]
    partes += [
        segmento(0xDB, b"\x00" + bytes(range(64))),        # DQT
        segmento(0xC0, b"\x08\x00\x10\x00\x10\x01\x01\x11\x00"),  # SOF0
        segmento(0xC4, b"\x00" + b"\x00" * 16),             # DHT
        segmento(0xDA, b"\x01\x01\x00\x00\x3f\x00"),        # SOS
        b"\x12\x34\xff\x00\x56",                            # datos de entropía con relleno
        b"\xff\xd9",
    ]
    return b"".join(partes)


class JPEGSeguroTests(unittest.TestCase):
    def test_limpia_todos_los_metadatos_y_conserva_la_imagen(self):
        original = jpeg_sintetico()
        self.assertEqual(sorted(metadatos(original)), [0xE1, 0xE1, 0xE2, 0xED, 0xFE])
        limpio = limpiar(original)
        self.assertEqual(metadatos(limpio), [])
        self.assertTrue(validar(limpio))
        self.assertTrue(limpio.endswith(b"\xff\xd9"))
        # APP0 y los segmentos de imagen se conservan; los datos tras SOS, intactos
        marcadores = [m for m, _, _ in segmentos(limpio)[0]]
        self.assertEqual(marcadores, [0xE0, 0xDB, 0xC0, 0xC4, 0xDA])
        self.assertIn(b"\x12\x34\xff\x00\x56\xff\xd9", limpio)
        self.assertNotIn(b"GPS", limpio)
        self.assertNotIn(b"autor", limpio)

    def test_orientacion_exif_se_lee_antes_de_limpiar(self):
        for orden, firma in (("little", b"II*\x00"), ("big", b"MM\x00*")):
            ifd = (8).to_bytes(4, orden)
            entrada = (0x0112).to_bytes(2, orden) + (3).to_bytes(2, orden) + (1).to_bytes(4, orden) \
                + (8).to_bytes(2, orden) + b"\x00\x00"
            tiff = firma + ifd + (1).to_bytes(2, orden) + entrada + b"\x00" * 4
            datos = jpeg_sintetico(con_metadatos=False).replace(
                b"\xff\xdb", segmento(0xE1, b"Exif\x00\x00" + tiff) + b"\xff\xdb", 1)
            self.assertEqual(orientacion_exif(datos), 8, orden)
            self.assertEqual(orientacion_exif(limpiar(datos)), 1, "tras limpiar ya no hay etiqueta")
        self.assertEqual(orientacion_exif(jpeg_sintetico()), 1, "EXIF sin etiqueta de orientación")

    def test_limpiar_es_idempotente(self):
        limpio = limpiar(jpeg_sintetico())
        self.assertEqual(limpiar(limpio), limpio)

    def test_rechaza_lo_que_no_es_jpeg_o_esta_truncado(self):
        with self.assertRaises(JPEGNoValido):
            limpiar(b"\x89PNG\r\n\x1a\n" + b"\x00" * 20)
        with self.assertRaises(JPEGNoValido):
            limpiar(jpeg_sintetico()[:40])
        sin_sos = b"\xff\xd8" + segmento(0xE0, b"JFIF\x00") + b"\xff\xd9"
        with self.assertRaises(JPEGNoValido):
            limpiar(sin_sos)
        with self.assertRaises(JPEGNoValido):
            validar(jpeg_sintetico())


class RevisarImagenesTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)

    def escribir(self, rel, datos):
        ruta = self.root / rel
        ruta.parent.mkdir(parents=True, exist_ok=True)
        ruta.write_bytes(datos)

    def test_catalogo_publico_lista_los_originales(self):
        self.assertIn("p1060026.jpg", originales_fotos())

    def test_render_no_local_rechaza_derivados_y_originales(self):
        self.escribir("assets/fotos-privadas/fot-03.jpg", limpiar(jpeg_sintetico()))
        self.escribir("img/P1060026.JPG", limpiar(jpeg_sintetico()))
        errores = revisar_imagenes(self.root, fotos_locales=False)
        self.assertTrue(any("render no local" in e for e in errores))
        self.assertTrue(any("original FOT-xx" in e for e in errores))

    def test_render_local_admite_derivados_limpios(self):
        self.escribir("assets/fotos-privadas/fot-03.jpg", limpiar(jpeg_sintetico()))
        self.assertEqual(revisar_imagenes(self.root, fotos_locales=True), [])

    def test_cualquier_jpeg_con_metadatos_falla(self):
        self.escribir("figuras/foto.jpg", jpeg_sintetico())
        self.escribir("figuras/rota.jpeg", b"\xff\xd8\xff\xe0\x00")
        errores = revisar_imagenes(self.root, fotos_locales=True)
        self.assertTrue(any("con metadatos" in e for e in errores))
        self.assertTrue(any("no válido" in e for e in errores))


@unittest.skipUnless(shutil.which("sips"), "derivar_fotos.py solo funciona con sips (macOS)")
class DerivarFotosTests(unittest.TestCase):
    def test_deriva_un_jpeg_real_sintetico_sin_metadatos(self):
        sys.path.insert(0, str(RAIZ / "scripts"))
        import derivar_fotos
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            # imagen sintética decodificable: se crea con sips a partir de un PNG mínimo
            png = tmp / "base.png"
            png.write_bytes(bytes.fromhex(
                "89504e470d0a1a0a0000000d4948445200000002000000020802000000fdd49a73"
                "0000001649444154789c63f8cfc0f01f0418182000062000d8e00bf5b2b5cf"
                "0000000049454e44ae426082"))
            original = tmp / "P0000001.JPG"
            subprocess.run(["sips", "-s", "format", "jpeg", str(png), "--out", str(original)],
                           capture_output=True, check=True)
            destino = tmp / "salida" / "fot-99.jpg"
            w, h = derivar_fotos.derivar(original, destino)
            self.assertEqual((w, h), (2, 2))
            self.assertEqual(metadatos(destino.read_bytes()), [])
            no_jpeg = tmp / "foto.png"
            shutil.copy(png, no_jpeg)
            with self.assertRaises(JPEGNoValido):
                derivar_fotos.derivar(no_jpeg, tmp / "salida" / "x.jpg")


if __name__ == "__main__":
    unittest.main()
