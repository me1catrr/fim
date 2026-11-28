# ADR-001 · Julia como lenguaje científico principal

- **Estado:** Aceptada (2026-11-27); revisada el 2026-11-28 (otros lenguajes
  como documentación).
- **Ámbito:** laboratorios, motor de referencia, generación de resultados.

## Contexto

El alumnado procede de Electricidad y Electrónica y debe llegar a Cálculo
Avanzado de Estructuras (655013), que usa MATLAB. Los proyectos previos del
autor (`resonancia`, `resistencia`) ya emplean Julia. Mantener laboratorios
equivalentes en varios lenguajes duplica el esfuerzo y reduce la profundidad.

## Decisión

- **Julia** es el lenguaje científico principal y común para todo el
  alumnado. Entorno docente: VS Code, extensión oficial de Julia, Claude Code,
  Git, GitHub y Quarto; Pluto.jl cuando aporte valor.
- **MATLAB, Python y otros lenguajes**: el código existente en ellos (CALFEM
  MATLAB y Python, repositorios previos, bibliografía) es **documentación**.
  - Se lee para entender métodos, algoritmos y ejemplos.
  - Lo que el curso necesite se adapta a Julia, citando la fuente.
  - No hay traducciones paralelas ni código docente propio en MATLAB o
    Python.
  - Sus resultados publicados u obtenidos por el equipo docente pueden servir
    de contraste independiente, guardados como datos con procedencia.
  - *(Sustituye a la versión del 2026-11-27, que preveía Python para
    verificación cruzada y equivalencias MATLAB/Octave de los ejemplos
    clave.)*
- **JavaScript/TypeScript** solo para construir el libro interactivo.
- **Lean 4** solo como profundización opcional.

## Alternativas consideradas

- Python principal: más familiar para parte del alumnado, pero sin continuidad
  con `resonancia` y con menor claridad para álgebra lineal densa y dispersa.
- Julia y Python equivalentes: duplicación sistemática, rechazada.

## Consecuencias

- `FIM.jl` crece de forma incremental (ADR-009) y es la referencia contra la
  que se contrastan los interactivos JS (ADR-002).
- El entorno Julia se fija con `Project.toml` y `Manifest.toml` en cuanto
  exista código; no antes.
- Toda actividad mantiene una vía equivalente sin servicios de IA de pago.
- La guía de 655013 pide conocimientos de MATLAB. El bloque estructural (Bloque III) no los
  enseña: transmite los conceptos (matriz elemental, ensamblaje, contorno,
  resolución) en Julia. La tabla de correspondencia con CALFEM (ADR-011)
  permite reconocerlos después en código MATLAB.
- Python se mantiene solo como herramienta de los scripts y tests de
  infraestructura del repositorio, no como lenguaje docente.

## Criterios de revisión

Revisar si la guía docente de 655013 cambia de herramienta o si la
evaluación de F00 muestra barreras de instalación significativas.
