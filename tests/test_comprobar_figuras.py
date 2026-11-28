"""Pruebas del informe de cobertura gráfica (scripts/comprobar_figuras.py)."""

import contextlib
import io
from pathlib import Path
import sys
import unittest

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / "scripts"))
from comprobar_figuras import cobertura, main  # noqa: E402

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


if __name__ == "__main__":
    unittest.main()
