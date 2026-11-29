"""Pruebas del informe de cobertura gráfica (scripts/comprobar_figuras.py)."""

import contextlib
import io
import tempfile
from pathlib import Path
import sys
import unittest

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / "scripts"))
from comprobar_figuras import cobertura, expandir, main  # noqa: E402

CAPITULO = '''
## 01 · Objetivos de aprendizaje
Excluido.

## 03 · Fundamentos y formulación

### Con figura de Quarto
::: {#fig-voladizo}
Pie.
:::

### Con imagen
![Esquema](figura.svg)

### Con SVG propio
```{=html}
<svg class="fim-fig fim-fig-ancha" viewBox="0 0 400 200"><title>T</title><desc>D</desc></svg>
```

### Con TikZ
{{< tikz muestra titulo="T" desc="D" >}}

### Con fotografía
{{< foto FOT-03 >}}

### Con la roseta incluida
{{< include ../../assets/figures/roseta/_roseta-e01.qmd >}}

### Con interactivo
```{ojs}
x = 1
```

### Con diagrama
```{mermaid}
flowchart LR
  A --> B
```

### Sin nada
Solo texto y $\\sigma = E\\varepsilon$.

### Con un SVG cualquiera
<svg viewBox="0 0 10 10"></svg>

### Registro del uso de IA {.sin-figura motivo="actividad de registro escrita"}
Texto.

### Excepción sin motivo {.sin-figura}
Texto.

## 07 · Trabajo posterior
Debe tener figura también: se revisa.

## 10 · Referencias
Excluido.

```markdown
### Esto es código, no un título
```
'''


class CoberturaGrafica(unittest.TestCase):
    def test_tipos_de_figura_excepciones_y_exclusiones(self):
        estados = dict(cobertura(CAPITULO))
        for titulo in ("Con figura de Quarto", "Con imagen", "Con SVG propio", "Con TikZ", "Con fotografía",
                       "Con la roseta incluida", "Con interactivo", "Con diagrama"):
            self.assertEqual(estados[titulo], "figura", titulo)
        self.assertEqual(estados["Sin nada"], "falta")
        self.assertEqual(estados["Con un SVG cualquiera"], "falta", "un SVG sin class fim-fig no cumple ADR-014")
        self.assertEqual(estados["Registro del uso de IA"], "excepción")
        self.assertEqual(estados["Excepción sin motivo"], "excepción sin motivo")
        self.assertEqual(estados["07 · Trabajo posterior"], "falta", "las prácticas y el trabajo posterior cuentan")
        for excluido in ("01 · Objetivos de aprendizaje", "10 · Referencias", "03 · Fundamentos y formulación",
                         "Esto es código, no un título"):
            self.assertNotIn(excluido, estados)

    def test_informe_no_falla_y_estricto_si(self):
        with contextlib.redirect_stdout(io.StringIO()) as salida:
            self.assertEqual(main([]), 0)
        self.assertIn("Cobertura gráfica (informe)", salida.getvalue())
        # Los capítulos reales tienen aún subsecciones sin figura: en modo estricto
        # el código de salida refleja si hay pendientes.
        with contextlib.redirect_stdout(io.StringIO()) as salida:
            codigo = main(["--estricto"])
        self.assertEqual(codigo, 1 if "ERROR:" in salida.getvalue() else 0)



class Includes(unittest.TestCase):
    """Las figuras de F01–F04 viven en parciales incluidos: figuras/_fig-*.qmd."""

    def setUp(self):
        self.dir = Path(tempfile.mkdtemp())
        (self.dir / "figuras").mkdir()

    def escribir(self, nombre, texto):
        ruta = self.dir / nombre
        ruta.write_text(texto, encoding="utf-8")
        return ruta

    def test_parcial_incluido_cuenta_como_figura(self):
        self.escribir("figuras/_fig-barra.qmd",
                      '::: {#fig-barra}\n```{=html}\n<svg class="fim-fig" viewBox="0 0 400 100"></svg>\n```\n\nPie.\n:::\n')
        cap = self.escribir("index.qmd", "### Con parcial\n\n{{< include figuras/_fig-barra.qmd >}}\n\n### Sin figura\nTexto.\n")
        avisos = []
        estados = dict(cobertura(expandir(cap, avisos)))
        self.assertEqual(avisos, [])
        self.assertEqual(estados, {"Con parcial": "figura", "Sin figura": "falta"})

    def test_include_anidado_y_relativo_al_fichero_que_incluye(self):
        self.escribir("figuras/_interno.qmd", "{{< tikz muestra titulo=\"T\" desc=\"D\" >}}\n")
        self.escribir("figuras/_externo.qmd", "{{< include _interno.qmd >}}\n")
        cap = self.escribir("index.qmd", "### Anidado\n{{< include figuras/_externo.qmd >}}\n")
        avisos = []
        self.assertEqual(dict(cobertura(expandir(cap, avisos))), {"Anidado": "figura"})
        self.assertEqual(avisos, [])

    def test_ciclo_e_include_inexistente_se_avisan_sin_colgarse(self):
        self.escribir("figuras/_a.qmd", "{{< include _b.qmd >}}\n")
        self.escribir("figuras/_b.qmd", "{{< include _a.qmd >}}\n")
        cap = self.escribir("index.qmd", "### Ciclo\n{{< include figuras/_a.qmd >}}\n\n### Roto\n{{< include figuras/_no.qmd >}}\n")
        avisos = []
        estados = dict(cobertura(expandir(cap, avisos)))
        self.assertTrue(any("circular" in a for a in avisos), avisos)
        self.assertTrue(any("no existe el include figuras/_no.qmd" in a for a in avisos), avisos)
        self.assertEqual(estados, {"Ciclo": "falta", "Roto": "falta"})

    def test_include_dentro_de_un_bloque_de_codigo_no_se_resuelve(self):
        self.escribir("figuras/_fig.qmd", "::: {#fig-x}\nx\n:::\n")
        cap = self.escribir("index.qmd", "### Ejemplo de sintaxis\n```markdown\n{{< include figuras/_fig.qmd >}}\n```\n")
        avisos = []
        self.assertEqual(dict(cobertura(expandir(cap, avisos))), {"Ejemplo de sintaxis": "falta"})

    def test_f01_real_cuenta_sus_parciales(self):
        f01 = RAIZ / "chapters/f01-elasticidad/index.qmd"
        if not (f01.parent / "figuras").is_dir():
            self.skipTest("F01 sin parciales de figuras")
        avisos = []
        con = sum(e == "figura" for _, e in cobertura(expandir(f01, avisos)))
        sin = sum(e == "figura" for _, e in cobertura(f01.read_text(encoding="utf-8")))
        self.assertEqual(avisos, [])
        self.assertGreater(con, sin, "los parciales incluidos deben contar")


if __name__ == "__main__":
    unittest.main()
