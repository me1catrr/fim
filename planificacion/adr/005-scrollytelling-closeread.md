# ADR-005 · *Scrollytelling*: Closeread frente a implementación propia

- **Estado:** Propuesta. Se decide tras el prototipo P04.

## Contexto

La narrativa «del campo solar a la discretización estructural» (F00 y F05)
puede beneficiarse de técnicas de *scrollytelling* propias del periodismo de
datos. Closeread es una extensión de Quarto para este fin; la alternativa es un
componente propio (Svelte o D3 + IntersectionObserver).

## Decisión propuesta

Comparar ambas opciones en P04 con el mismo contenido y elegir según:

- Utilidad docente y uso real en clase.
- Movimiento reducido respetado; lectura lineal completa sin JavaScript.
- Mantenimiento: versión fijada, licencia verificada, compatibilidad con
  `type: book` y Quarto 1.10.
- Coste de autoría para el profesorado.

## Consecuencias

Si ninguna opción cumple los criterios, la narrativa se resuelve con figuras
anotadas estáticas y secuencias de pasos, sin *scrollytelling*.
