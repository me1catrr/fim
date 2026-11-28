# Registro de ilustraciones de FigureLabs

Adaptado de `resistencia@3b2d487`, `recursos/fig/REGISTRO-FIGURELABS.md`
(© 2026 Rafael Castro Triguero; contenido CC BY-SA 4.0). Cambios en FIM:
columnas de licencia, datos enviados y revisión científica; reglas de ADR-014.

**Estado de la licencia: por verificar.** Las condiciones de uso y la licencia
de las imágenes de FigureLabs no se han comprobado ni registrado en
`planificacion/procedencia.md`. Mientras tanto, **ninguna imagen de FigureLabs
se versiona ni se incorpora al libro**: sus resultados son borradores locales
(ADR-014, «FigureLabs»).

**Cupo propuesto:** 10 ilustraciones en todo el bloque, a confirmar por el
profesor. Usadas: **1** (ninguna incorporada); una propuesta más sin generar.

## Reglas (ADR-014)

- **Solo ilustración:** portada, aplicaciones industriales, reconstrucciones
  históricas, infografías. Nunca geometría, cotas, ángulos, signos, apoyos ni
  cargas de referencia: eso es SVG propio o TikZ.
- **Nunca se envía** a FigureLabs ninguna fotografía FOT-xx, ningún documento
  de `privado/` ni material de terceros.
- **Antes de versionar una imagen:**
  1. verificar y registrar la licencia y las condiciones de uso;
  2. revisión científica (sentidos de las cargas, geometría, rótulos), con el
     revisor científico y el visto bueno del profesor;
  3. texto alternativo y pie con «Ilustración generada con IA (FigureLabs)»;
  4. registro en `planificacion/procedencia.md` (método, prompt, licencia).
- **Fuente editable:** el prompt completo se guarda aquí; el resultado no es
  determinista.
- Las imágenes llevan marca de agua digital (SynthID) y se declaran siempre
  como generadas con IA.

## Registro

| N.º | Fecha | Prompt (resumen) | Datos enviados | Resultado | Revisión técnica | Licencia | Uso |
|:--|:--|:--|:--|:--|:--|:--|:--|
| 1 | 2026-11-28 | Prototipo P06: roseta extensométrica rectangular de E01 (galgas a 0°, 45° y 90°) con los ejes de ADR-012 | No consta en P06; por confirmar con quien lo generó | Trabajo `job_2126718515594235906`, 50 créditos | **No apta como referencia:** las galgas no parten de un punto común, el arco de 45° no nace en el vértice y un rótulo está duplicado (ADR-014, tabla de P06) | Por verificar | **No incorporada.** Sirvió para decidir la política gráfica; la roseta de E01 se dibuja en SVG propio |
| 2 | 2026-11-28 | **Propuesta, no generada.** Ilustración para la portada: un lazo de colectores cilindroparabólicos en un campo solar genérico, con el tubo receptor y los brazos visibles, sin rótulos ni cotas | Ninguno (no se ha enviado nada) | — | Si se genera: revisar que el reflector sea parabólico, que el receptor esté en el foco y que no reproduzca una planta concreta | Por verificar | **Sin incorporar.** La portada usa SVG propio (anatomía, recorrido E00–E05 y lenguaje gráfico). Solo se generaría si el profesor lo pide y tras verificar la licencia |
