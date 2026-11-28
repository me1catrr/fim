# ADR-003 · Svelte + TypeScript + Vite aislado y condicionado

- **Estado:** Propuesta. Se acepta o rechaza tras el prototipo P02.

## Contexto

El profesor autoriza Node/npm y Svelte como decisión arquitectónica,
condicionada a demostrar su utilidad. El núcleo editorial (Quarto, OJS,
Observable Plot, D3, SVG) cubre la mayoría de visualizaciones sin compilación.

## Decisión propuesta

- Svelte, TypeScript y Vite solo para interactivos de mayor complejidad
  (ensamblaje matricial, editor de la costilla transversal), en un *workspace*
  aislado en `interactive/` con versiones fijadas (`package-lock.json`).
- El libro debe seguir siendo útil sin JavaScript y renderizable sin Node si
  el paquete compilado no está disponible (vista estática alternativa).
- Si la salida compilada se versiona o se compila en CI (`pre-render`) se
  decide en este ADR tras P02.

## Criterios de aceptación (P02)

- Matriz de rigidez idéntica al núcleo Julia mínimo (ADR-009) en ≥3
  benchmarks, con tolerancias abs+rel.
- Build reproducible desde cero en local y en CI, compatible con GitHub Pages.
- Utilidad docente demostrada (ayuda a comprender el ensamblaje y a detectar
  errores de GDL). Accesible por teclado; vista sin JS.
- Rendimiento: ≈150 kB comprimidos como objetivo, no como límite.

## Consecuencias si se acepta

Node pasa a ser dependencia de build documentada; el alumnado no necesita
aprender Svelte ni TypeScript.
