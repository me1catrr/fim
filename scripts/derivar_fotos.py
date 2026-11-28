"""Genera los derivados web de las fotografías propias (FOT-xx), solo en local.

Lee los originales de privado/ (fuera de Git), los reduce a ≤ 1600 px con
`sips` (macOS), elimina los metadatos respetando la estructura JPEG y los
escribe en assets/fotos-privadas/ (ignorada por Git). Solo admite JPEG.
Después valida cada derivado: estructura correcta, sin APP1–APP15 ni COM, y
que `sips` lo vuelve a leer con las dimensiones esperadas.

Uso: python3 scripts/derivar_fotos.py
Para ver las fotos en el render local: FIM_FOTOS_LOCALES=1 quarto render
Código original de FIM (MIT). Ver planificacion/fuentes-historia-datos.md, parte E.
"""

import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from jpeg_seguro import JPEGNoValido, es_jpeg, limpiar, orientacion_exif, validar  # noqa: E402

RAIZ = Path(__file__).resolve().parents[1]
ORIGEN = RAIZ / "privado"
DESTINO = RAIZ / "assets" / "fotos-privadas"
LADO_MAXIMO = 1600
EXTENSIONES = {".jpg", ".jpeg"}


def catalogo(ruta=RAIZ / "data" / "fotos.yml"):
    """Pares (original, derivado) del catálogo público (YAML simple, sin dependencias)."""
    fotos, actual = [], {}
    for linea in ruta.read_text(encoding="utf-8").splitlines():
        m = re.match(r"^\s*-?\s*(id|original|derivado):\s*(\S+)\s*$", linea)
        if not m:
            continue
        if m.group(1) == "id" and actual:
            fotos.append(actual)
            actual = {}
        actual[m.group(1)] = m.group(2)
    if actual:
        fotos.append(actual)
    return fotos


def dimensiones(ruta):
    salida = subprocess.run(
        ["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(ruta)],
        capture_output=True, text=True, check=True,
    ).stdout
    w = int(re.search(r"pixelWidth:\s*(\d+)", salida).group(1))
    h = int(re.search(r"pixelHeight:\s*(\d+)", salida).group(1))
    return w, h


# Giro horario que aplica sips (-r) según la etiqueta EXIF Orientation.
GIRO = {1: 0, 3: 180, 6: 90, 8: 270}


def derivar(original, destino):
    if original.suffix.lower() not in EXTENSIONES or not es_jpeg(original.read_bytes()[:3]):
        raise JPEGNoValido(f"{original.name}: formato no admitido (solo JPEG)")
    orientacion = orientacion_exif(original.read_bytes())
    if orientacion not in GIRO:
        raise JPEGNoValido(f"{original.name}: orientación EXIF {orientacion} (espejada) no admitida")
    with tempfile.TemporaryDirectory() as tmp:
        reducido = Path(tmp) / "reducido.jpg"
        orden = ["sips", "-s", "format", "jpeg", "-s", "formatOptions", "82"]
        if GIRO[orientacion]:  # los píxeles se giran antes de perder la etiqueta EXIF
            orden += ["-r", str(GIRO[orientacion])]
        if max(dimensiones(original)) > LADO_MAXIMO:  # solo reduce; nunca amplía
            orden += ["-Z", str(LADO_MAXIMO)]
        subprocess.run(orden + [str(original), "--out", str(reducido)], capture_output=True, check=True)
        esperado = dimensiones(reducido)
        limpio = limpiar(reducido.read_bytes())
    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_bytes(limpio)
    validar(destino.read_bytes())
    leidas = dimensiones(destino)
    if leidas != esperado or max(leidas) > LADO_MAXIMO:
        raise JPEGNoValido(f"{destino.name}: dimensiones {leidas} inesperadas")
    return leidas


def main():
    if shutil.which("sips") is None:
        print("ERROR: hace falta `sips` (macOS). Las fotos solo se derivan en el equipo del profesor.")
        return 1
    errores = 0
    for foto in catalogo():
        original = ORIGEN / foto["original"]
        destino = DESTINO / foto["derivado"]
        if not original.is_file():
            print(f"AVISO: falta {original.relative_to(RAIZ)}; se omite {foto['id']}")
            continue
        try:
            w, h = derivar(original, destino)
            print(f"{foto['id']}: {destino.relative_to(RAIZ)} ({w}×{h}, sin metadatos)")
        except (JPEGNoValido, subprocess.CalledProcessError) as e:
            errores += 1
            print(f"ERROR {foto['id']}: {e}")
    return 1 if errores else 0


if __name__ == "__main__":
    sys.exit(main())
