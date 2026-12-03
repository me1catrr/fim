"""Comprueba el HTML local de Quarto sin dependencias ni acceso a la red."""

import argparse
import os
import re
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

# Carpetas del repositorio que nunca deben aparecer en el sitio generado:
# material privado (no versionado) y planificación interna (versionada, pero
# no publicable en Pages).
NO_PUBLICABLES = ("privado", "planificacion", "plantillas", "tests", "_book", "_book-pruebas")

sys.path.insert(0, str(Path(__file__).resolve().parent))
from jpeg_seguro import JPEGNoValido, metadatos  # noqa: E402

RAIZ_REPO = Path(__file__).resolve().parents[1]

# Referencias internas que el alumnado no puede abrir (directriz del profesor
# del 2026-12-03, AGENTS.md): identificadores de ADR y secciones «§n» de los
# documentos de planificación. Se buscan en el texto visible y en los atributos
# que leen los lectores de pantalla; el código mostrado y los comentarios HTML
# quedan fuera, porque la regla permite citarlas ahí.
REFERENCIA_INTERNA = re.compile(r"\bADR-\d{3}\b|§\s*\d")
ATRIBUTOS_VISIBLES = ("alt", "title", "aria-label", "aria-description", "placeholder")
ETIQUETAS_SIN_TEXTO = {"script", "style", "pre", "code", "template", "noscript"}

# Páginas que aún muestran referencias internas y cuya sesión las está
# quitando. Lista TEMPORAL: cada sesión retira su página al terminar, y la
# comprobación avisa cuando una página de la lista ya está limpia.
REFERENCIAS_PENDIENTES = {
    "index.html",                               # la limpian los PR #57 y #59
    "chapters/f00-preparacion/index.html",
    "chapters/f01-elasticidad/index.html",
    "chapters/f02-resistencia-energia/index.html",
    "chapters/f03-flexibilidad/index.html",
    "chapters/f04-rigidez/index.html",
}
# Las páginas del perfil «pruebas» son del equipo docente y no se publican:
# pueden citar ADR para documentar qué comprueban.
CARPETAS_DEL_EQUIPO = ("pruebas",)


def originales_fotos(catalogo=RAIZ_REPO / "data" / "fotos.yml"):
    """Nombres (en minúsculas) de los originales FOT-xx, que nunca pueden publicarse."""
    if not catalogo.is_file():
        return set()
    texto = catalogo.read_text(encoding="utf-8")
    return {m.lower() for m in re.findall(r"^\s*original:\s*(\S+)", texto, re.M)}


def revisar_imagenes(root, fotos_locales=None):
    """Errores de imágenes: originales FOT-xx, derivados en un render no local y
    cualquier JPEG con metadatos (APP1–APP15, COM) o estructura no válida."""
    if fotos_locales is None:
        fotos_locales = os.environ.get("FIM_FOTOS_LOCALES") == "1"
    originales = originales_fotos()
    errores = []
    for path in sorted(root.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(root)
        if path.name.lower() in originales:
            errores.append(f"{rel}: fotografía original FOT-xx en el sitio")
        if "fotos-privadas" in rel.parts and not fotos_locales:
            errores.append(f"{rel}: derivado de foto en un render no local (FIM_FOTOS_LOCALES≠1)")
        if path.suffix.lower() in {".jpg", ".jpeg"}:
            try:
                restantes = metadatos(path.read_bytes())
            except JPEGNoValido as e:
                errores.append(f"{rel}: JPEG no válido ({e})")
                continue
            if restantes:
                errores.append(f"{rel}: JPEG con metadatos ({', '.join(f'FF{m:02X}' for m in restantes)})")
    return errores


class Page(HTMLParser):
    def __init__(self, text):
        super().__init__(convert_charrefs=True)
        self.ids = set()
        self.links = []
        self.errors = []
        self.lang = ""
        self.viewport = False
        self.main = False
        self.in_title = False
        self.title = ""
        self.oculto = 0          # profundidad dentro de script, style, pre, code…
        self.visible = []        # texto que ve o escucha el alumnado
        self.feed(text)
        self.close()

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        identifier = attrs.get("id")
        # Con tema claro y oscuro, Quarto repite a propósito el id de las
        # hojas de estilo alternativas (<link class="quarto-color-scheme…">)
        # para conmutarlas. No son destinos de enlace: no se comprueban.
        alternativa = tag == "link" and "quarto-color-scheme" in (
            attrs.get("class") or ""
        )
        if identifier and not alternativa:
            if identifier in self.ids:
                self.errors.append(f"id duplicado: {identifier}")
            self.ids.add(identifier)
        if tag == "html":
            self.lang = attrs.get("lang", "")
        if tag == "meta" and attrs.get("name") == "viewport":
            self.viewport = "width=device-width" in attrs.get("content", "")
        if tag == "main":
            self.main = True
        if tag == "title":
            self.in_title = True
        if tag == "img" and "alt" not in attrs:
            self.errors.append("imagen sin atributo alt")
        if tag in ETIQUETAS_SIN_TEXTO:
            self.oculto += 1
        elif not self.oculto:
            self.visible.extend(attrs[a] for a in ATRIBUTOS_VISIBLES if attrs.get(a))
        for name in ("href", "src", "poster"):
            if attrs.get(name):
                self.links.append(attrs[name])

    def handle_endtag(self, tag):
        if tag == "title":
            self.in_title = False
        if tag in ETIQUETAS_SIN_TEXTO and self.oculto:
            self.oculto -= 1

    def handle_data(self, data):
        if self.in_title:
            self.title += data
        if not self.oculto:
            self.visible.append(data)

    def referencias_internas(self):
        """Referencias internas («ADR-0xx», «§n») en el texto visible, con contexto."""
        texto = " ".join(" ".join(self.visible).split())
        return [
            texto[max(0, m.start() - 40):m.end() + 20]
            for m in REFERENCIA_INTERNA.finditer(texto)
        ]


def check_site(root, avisos=None, pendientes=REFERENCIAS_PENDIENTES):
    """Devuelve errores; comprueba ficheros y fragmentos, no URLs externas.

    En `avisos` (lista opcional) se anotan las páginas de `pendientes` que ya no
    muestran referencias internas y pueden salir de la lista.
    """
    if avisos is None:
        avisos = []
    root = Path(root).resolve()
    if not (root / "index.html").is_file():
        return ["No existe index.html; ejecutar primero quarto render."]
    pages = {
        path.resolve(): Page(path.read_text(encoding="utf-8"))
        for path in root.rglob("*.html")
    }
    errors = [
        f"{path.relative_to(root)}: contenido no publicable en el sitio"
        for path in sorted(root.rglob("*"))
        if path.relative_to(root).parts[0] in NO_PUBLICABLES
        and path.is_file()
    ]
    errors.extend(revisar_imagenes(root))
    for path, page in pages.items():
        label = str(path.relative_to(root))
        issues = list(page.errors)
        if not page.lang.lower().startswith("es"):
            issues.append("falta idioma español")
        if not page.viewport:
            issues.append("falta viewport responsive")
        if not page.main:
            issues.append("falta elemento main")
        if not page.title.strip():
            issues.append("falta título")
        relativa = path.relative_to(root)
        referencias = (
            [] if relativa.parts[0] in CARPETAS_DEL_EQUIPO else page.referencias_internas()
        )
        if referencias and relativa.as_posix() not in pendientes:
            ejemplos = " · ".join(f"«…{r}…»" for r in referencias[:3])
            issues.append(
                f"{len(referencias)} referencia(s) interna(s) visible(s) para el "
                f"alumnado (ADR-0xx o §n): {ejemplos}"
            )
        elif not referencias and relativa.as_posix() in pendientes:
            avisos.append(f"{label}: ya no muestra referencias internas; quítala de REFERENCIAS_PENDIENTES")
        for link in page.links:
            parts = urlsplit(link)
            if parts.scheme or parts.netloc:
                continue
            local = unquote(parts.path)
            target = (
                root / local.lstrip("/") if local.startswith("/")
                else path.parent / local if local else path
            ).resolve()
            if not target.is_relative_to(root):
                issues.append(f"enlace fuera del sitio: {link}")
                continue
            if target.is_dir():
                target = target / "index.html"
            if not target.is_file():
                issues.append(f"destino inexistente: {link}")
                continue
            fragment = unquote(parts.fragment)
            # Los fragmentos de PDF/SVG y las directivas de texto no son ids HTML.
            if target in pages and fragment and not fragment.startswith(":~:text="):
                anchor = fragment.split(":~:text=", 1)[0]
                if anchor and anchor not in pages[target].ids:
                    issues.append(f"fragmento inexistente: {link}")
        errors.extend(f"{label}: {issue}" for issue in issues)
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "site", nargs="?", type=Path,
        default=Path(__file__).resolve().parents[1] / "_book",
    )
    args = parser.parse_args()
    avisos = []
    errors = check_site(args.site, avisos)
    for aviso in avisos:
        print(f"AVISO: {aviso}")
    if errors:
        for error in errors:
            print(f"ERROR: {error}")
        return 1
    print("HTML, recursos y enlaces internos: OK.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
