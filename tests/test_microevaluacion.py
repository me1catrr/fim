"""Pruebas del comprobador de cobertura de la microevaluación formativa."""

from pathlib import Path
import sys
import unittest

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / "scripts"))
from comprobar_microevaluacion import main, sin_actividad  # noqa: E402

CAPITULO = '''
## 01 · Objetivos de aprendizaje
Texto sin actividad: está excluido.

## 03 · Fundamentos y formulación

### Tensor de deformaciones
Explicación.

::: {#f01-q1 .ejercicio tipo="vf" duracion="1"}
x
:::

### Ley de Hooke generalizada
Explicación sin actividad.

### Ecuaciones de equilibrio {.agrupada motivo="se comprueba junto con el contorno"}
Explicación.

### Condiciones de contorno {.agrupada}
Sin motivo.

## 05 · Problemas resueltos
{{< pregunta f01-q7 >}}

## 07 · Trabajo posterior
Excluido.

```markdown
### Esto es código, no un título
```
'''


class MicroevaluacionTests(unittest.TestCase):
    def test_detecta_subsecciones_sin_actividad(self):
        faltan = sin_actividad(CAPITULO)
        self.assertEqual(faltan, ["Ley de Hooke generalizada",
                                  "Condiciones de contorno (excepción .agrupada sin motivo)"])

    def test_capitulo_completo_pasa(self):
        texto = CAPITULO.replace("Explicación sin actividad.", "{{< pregunta f01-q2 >}}")
        texto = texto.replace("{.agrupada}", '{.agrupada motivo="ver ecuaciones de equilibrio"}')
        self.assertEqual(sin_actividad(texto), [])

    def test_los_capitulos_reales_cumplen(self):
        self.assertEqual(main(), 0)


if __name__ == "__main__":
    unittest.main()
