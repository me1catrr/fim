# F01 · Práctica E01 en Julia

De la roseta extensométrica a las tensiones principales en el alma del brazo
del colector (tensión plana). Solo biblioteca estándar de Julia (≥ 1.10).

| Fichero | Para qué |
|:--|:--|
| `practica_e01.jl` | Plantilla del alumnado: siete funciones marcadas con «TU CÓDIGO». |
| `comprobar.jl` | Ejecuta los tests independientes sobre tu plantilla. |
| `pruebas_e01.jl` | Los tests: formas cerradas, otra vía de cálculo, casos físicos, datos no válidos y valores de `data/referencia/f01.json`. |
| `solucion/practica_e01.jl` | Solución de referencia. Consúltala después de intentarlo. |
| `test/runtests.jl` | Los mismos tests sobre la solución (integración continua). |

Desde la raíz del repositorio:

```sh
julia code/julia/f01/comprobar.jl             # comprueba tu práctica
julia code/julia/f01/practica_e01.jl          # imprime el informe del punto E01
julia code/julia/f01/test/runtests.jl         # tests de la solución
```

Antes de programar, escribe tu predicción (orden de magnitud y signo de σx,
τxy y σ₁) y fija tus referencias independientes. Mientras queden funciones por
completar, `comprobar.jl` solo lista las que faltan; con todas completas, pasa los tests.

Código original de FIM (MIT).
