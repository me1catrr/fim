"""Estructura, limpieza y validación de JPEG sin dependencias (stdlib).

Lo usan scripts/derivar_fotos.py (para limpiar los derivados) y
scripts/check_site.py (para rechazar en el sitio cualquier JPEG con
metadatos). Código original de FIM (MIT).

Un JPEG es: SOI (FFD8) · segmentos con longitud · SOS (FFDA) · datos de
entropía · EOI (FFD9). Se eliminan APP1–APP15 (EXIF, XMP, ICC, IPTC…) y COM
(FFFE); se conservan APP0 (JFIF) y todos los segmentos de imagen.
"""

SOI = b"\xff\xd8"
EOI = b"\xff\xd9"
APP0 = 0xE0
SOS = 0xDA
COM = 0xFE
SIN_LONGITUD = {0x01} | set(range(0xD0, 0xD8))  # TEM y RSTn


class JPEGNoValido(ValueError):
    """El fichero no tiene una estructura JPEG válida."""


def es_jpeg(datos):
    return datos[:3] == b"\xff\xd8\xff"


def segmentos(datos):
    """Devuelve [(marcador, inicio, fin)] hasta SOS incluido, y la posición de SOS.

    Lanza JPEGNoValido si la estructura no es correcta.
    """
    if not datos.startswith(SOI):
        raise JPEGNoValido("no empieza por SOI")
    if not datos.rstrip(b"\x00").endswith(EOI):
        raise JPEGNoValido("no termina en EOI")
    lista = []
    i = 2
    while i < len(datos):
        if datos[i] != 0xFF:
            raise JPEGNoValido(f"se esperaba un marcador en {i}")
        while i < len(datos) and datos[i] == 0xFF:  # bytes de relleno
            i += 1
        if i >= len(datos):
            raise JPEGNoValido("marcador truncado")
        marcador = datos[i]
        inicio = i - 1
        i += 1
        if marcador in SIN_LONGITUD:
            lista.append((marcador, inicio, i))
            continue
        if i + 2 > len(datos):
            raise JPEGNoValido("longitud de segmento truncada")
        longitud = int.from_bytes(datos[i:i + 2], "big")
        if longitud < 2 or i + longitud > len(datos):
            raise JPEGNoValido(f"longitud de segmento no válida en {inicio}")
        fin = i + longitud
        lista.append((marcador, inicio, fin))
        if marcador == SOS:
            return lista, inicio
        i = fin
    raise JPEGNoValido("no hay segmento SOS")


def metadatos(datos):
    """Marcadores de metadatos presentes (APP1–APP15 y COM) antes de SOS."""
    lista, _ = segmentos(datos)
    return [m for m, _, _ in lista if (APP0 < m <= 0xEF) or m == COM]


def limpiar(datos):
    """Copia del JPEG sin APP1–APP15 ni COM, respetando la estructura."""
    if not es_jpeg(datos):
        raise JPEGNoValido("no es un JPEG")
    lista, inicio_sos = segmentos(datos)
    salida = bytearray(SOI)
    for marcador, inicio, fin in lista:
        if marcador == SOS:
            break
        if (APP0 < marcador <= 0xEF) or marcador == COM:
            continue
        salida += datos[inicio:fin]
    salida += datos[inicio_sos:]  # SOS, datos de entropía y EOI, tal cual
    resultado = bytes(salida)
    validar(resultado)
    return resultado


def validar(datos):
    """Comprueba estructura y ausencia de metadatos; lanza JPEGNoValido si falla."""
    restantes = metadatos(datos)
    if restantes:
        raise JPEGNoValido("quedan metadatos: " + ", ".join(f"FF{m:02X}" for m in restantes))
    return True


def orientacion_exif(datos):
    """Etiqueta EXIF Orientation (0x0112) de IFD0; 1 si no existe.

    Hace falta leerla ANTES de limpiar: al quitar el EXIF se pierde y la imagen
    se mostraría girada. 1 = normal; 3 = 180°; 6 = 90° horario; 8 = 270° horario.
    """
    lista, _ = segmentos(datos)
    for marcador, inicio, fin in lista:
        if marcador != 0xE1:
            continue
        carga = datos[inicio + 4:fin]
        if not carga.startswith(b"Exif\x00\x00"):
            continue
        tiff = carga[6:]
        if len(tiff) < 8 or tiff[:2] not in (b"II", b"MM"):
            return 1
        orden = "little" if tiff[:2] == b"II" else "big"
        ifd = int.from_bytes(tiff[4:8], orden)
        if ifd + 2 > len(tiff):
            return 1
        n = int.from_bytes(tiff[ifd:ifd + 2], orden)
        for k in range(n):
            e = ifd + 2 + 12 * k
            if e + 12 > len(tiff):
                break
            if int.from_bytes(tiff[e:e + 2], orden) == 0x0112:
                return int.from_bytes(tiff[e + 8:e + 10], orden)
    return 1
