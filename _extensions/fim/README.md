# Extensión `fim` (Quarto)

Componentes comunes del libro FIM · Bloque III. Se registra en `_quarto.yml`
con `filters: [fim]`; los shortcodes se cargan solos. Procedencia de cada
pieza: `planificacion/procedencia.md` (R-01…R-14).

**Regla general:** cualquier contrato mal formado **hace fallar el render**
(salida con código 1). No se publica nada roto. Lo comprueba
`tests/test_extension_quarto.py`.

## Cajas didácticas (`bloques.lua`)

**Uso:** `::: {.clase titulo="…"} … :::`. El rótulo es texto y el icono lo
pone el CSS, así que el color nunca es la única señal.

| Clase | Rótulo |
|:--|:--|
| `antes`, `durante`, `despues` | Momentos del capítulo (Plan Maestro §2) |
| `definicion`, `teorema`, `ejemplo`, `idea-clave` | Contenido |
| `hipotesis`, `convenio`, `verificacion` | Hipótesis y validez · Convenio de signos (ADR-010) · Verificación |
| `advertencia`, `errores` | Avisos |
| **Culturales**: `historia`, `idea-calculo`, `mundo-real`, `sabias`, `fallo` | Historia de la ingeniería · La idea que cambió el cálculo · Ingeniería en el mundo real · ¿Sabías que…? · Cuando la ingeniería falla. **Obligatorio** `::: fuentes` dentro: sin él, el render falla. Opcional `::: reflexion` |
| `clase-dato` con `clase="DOC-LA|DOC-OP|NOR|MED|NUM|IDE|SIN|HIP"` | Clase de dato (ADR-007). Un código desconocido hace fallar el render |
| `profundizar`, `resolucion`, `codigo` | Bloques plegables (`<details>`) |

**Directriz editorial** (2026-11-28):

- una o dos fichas culturales por capítulo, sin minutos añadidos;
- fuentes registradas en `planificacion/fuentes-historia-datos.md`;
- imágenes con atribución y licencia en `planificacion/procedencia.md`.

## Código desde fichero probado (`codigo.lua`)

```
{{< codigo archivo="code/julia/…/archivo.jl" region="nombre" lang="julia" >}}
```

- **Origen:** solo líneas entre `#region nombre` y `#endregion` de un fichero
  **ejecutable y probado**.
- **Obligatorio:** el fichero debe estar citado en algún test (lo exige
  `tests/test_validacion_separada.py`).
- **Errores:** si falta el fichero o la región, el render falla.

## Cifras desde JSON (`num.lua`)

```
{{< num archivo ruta.con.puntos dec=2 unidad=kN·m >}}
```

- **Origen:** lee `data/referencia/<archivo>.json`, generado en Julia
  (ADR-002). Otra carpeta se indica con el metadato `fim-referencia`.
- **Formato:** coma decimal y espacio no separable antes de la unidad.
- **Errores:** si falta la clave, el render falla.

## Ejercicios autocorregibles (`ejercicios.lua` + `assets/js/ejercicios*.js`)

```
::: {#id-estable .ejercicio tipo="numerico" nivel="2" intentos="3"
     respuesta="12.5" tolrel="0.01" unidad="kN"}
Enunciado.

::: {.diagnostico caso="signo"}
Explicación específica de ese error.
:::
::: pista
…
:::
::: solucion
Solución explicada.
:::
:::
```

**Tipos:** `opcion` (única o múltiple), `vf` (con `razonado="si"`),
`numerico`, `error`, `prediccion`, `grafica`, `reflexion`, `oral` y
`problema`.

**Atributos:**

| Atributo | Contenido |
|:--|:--|
| `id` | Obligatorio y estable: el progreso se guarda en el navegador con la clave `fim.ej.v1.<id>` |
| `respuesta` | Numérica, obligatoria en los ejercicios numéricos |
| `tol` / `tolrel` | Tolerancia absoluta y relativa, no negativas. Vale la mayor; si no se dan, 1 % relativo |
| `unidad` | De la tabla cerrada: N, kN, m, mm, Pa, MPa, GPa, N·m, kN·m, rad, ° |
| `intentos` | Número máximo de intentos |
| `nivel` | 1–4 |
| `duracion` | Minutos (0–15): insignia «≈ N min» |
| `fuente` | `"archivo ruta.con.puntos"`: el valor esperado sale del JSON de referencia (ADR-002). **Obligatorio en los numéricos de `chapters/`** |
| `desbloquea` | Solo en `prediccion`: id (sin `#`) del interactivo que permanece bloqueado (`inert` y aviso textual) hasta fijar la predicción |

**Cómo se lee la respuesta del alumnado:**

- **Números:** coma o punto decimal, signo menos tipográfico, `3,07·10^-2`,
  `3,07×10⁻²`, `3,07e-2`.
- **Unidades:** con unidad se convierte a la esperada (`12 500 N` vale como
  `12,5 kN`); sin unidad se toma la esperada.
- **Entradas no válidas no gastan intento:** vacía, no numérica, unidad
  desconocida o de otra magnitud.

**Diagnóstico de errores esperados** (solo en ejercicios numéricos; se
muestra el primero que coincide, con la misma tolerancia):

| Caso | Se activa cuando la respuesta… |
|:--|:--|
| `signo` | es −(esperado): convenio u orientación |
| `unidades` | es esperado·10^(±3k): mm/m, kN/N, MPa/Pa… |
| `factor` con `factor="2"` | es esperado·factor |
| `valor` con `valor="…"` | coincide con un resultado erróneo concreto (ejes local y global intercambiados…) |
| `otro` | no coincide con ninguno de los anteriores |

**Reglas de microevaluación en `chapters/`**, comprobadas en el render
(directriz del 2026-11-28):

- intentos ilimitados: el atributo `intentos` está prohibido;
- toda actividad lleva `::: solucion` explicada;
- cada opción lleva su retroalimentación;
- cada numérico lleva al menos una pista o un diagnóstico y usa `fuente`;
- no se muestran puntuaciones ni recuento de intentos.

La cobertura por subsección la comprueba
`scripts/comprobar_microevaluacion.py`; una excepción se declara con
`{.agrupada motivo="…"}`.

**Solución y razonamiento:** `::: solucion` y `::: razonamiento` se
despliegan tras el primer intento. Sin JavaScript todo queda visible.

## Banco de preguntas (`pregunta.lua`)

**Uso:** `{{< pregunta id >}}` o `{{< pregunta todas [nivel=2] [clase=true] >}}`.
La página declara `preguntas: archivo.yml`.

**Claves permitidas** (cualquier otra hace fallar el render):

- `id`, `tipo`, `nivel`, `clase`, `intentos`;
- `enunciado`;
- `opciones: [{texto, correcta, feedback}]`;
- `respuesta` o `fuente: "archivo ruta"`, que toma el número del JSON de
  referencia;
- `tol`, `tolrel`, `unidad`, `razonado`, `multiple`;
- `pistas`, `solucion`, `razonamiento`;
- `diagnosticos: [{caso, factor, valor, texto}]`;
- `duracion`, `desbloquea`.

## Estado del capítulo (`estado_capitulo.lua`)

**Uso:** página con `capitulo-id: F04`, y entrada en `_versiones.yml`:

```yaml
versiones:
  F04: { version: "0.1", estado: borrador-ia, revision: "…" }
```

**Dos estados independientes:**

1. **Científico y editorial:** `borrador-ia` → `revision-cientifica` →
   `revision-computacional` → `revision-tecnologica` → `aprobado-docente`.
   Lo asigna siempre una persona; ningún script lo eleva (lo comprueba un
   test).
2. **Comprobación informática:** render, pruebas, datos, accesibilidad y
   navegador. Sale de `_estado-informatico.json`, que genera CI con
   `scripts/estado_informatico.py`. La etiqueta visible nunca dice
   «validado».

## Fotografías locales (`foto.lua`)

**Uso:** `{{< foto FOT-03 >}}`, con el catálogo público en `data/fotos.yml`.

- **Por defecto**, alternativa textual: descripción y pie de la central.
- **La imagen solo aparece** si el render es local con
  `FIM_FOTOS_LOCALES=1` y existe el derivado en `assets/fotos-privadas/`
  (carpeta ignorada).
- **Derivados:** los genera `python3 scripts/derivar_fotos.py` (solo JPEG,
  macOS/`sips`). Respeta la orientación EXIF, elimina APP1–APP15 y COM y
  valida el resultado.
- **Comprobación:** `scripts/check_site.py` rechaza originales, derivados en
  un render no local y cualquier JPEG con metadatos.
