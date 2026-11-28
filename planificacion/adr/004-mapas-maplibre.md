# ADR-004 · Mapa de contexto con MapLibre

- **Estado:** Propuesta. Se decide tras el prototipo P05.

## Contexto

El contexto territorial e industrial de La Africana y de la tecnología
termosolar puede aportar valor en F00. Mapbox GL JS requiere *token* de acceso y
aceptar sus términos; en un repositorio público el *token* queda expuesto
(aunque pueda restringirse por URL). MapLibre GL JS es una bifurcación de
código abierto que no requiere *token*, pero necesita un proveedor de teselas.

## Decisión propuesta

- MapLibre como opción preferente, solo si P05 demuestra utilidad docente.
- Antes de adoptarlo: verificar licencia de la biblioteca, proveedor de
  teselas, estilos, atribuciones obligatorias, límites y términos de uso.
- Ningún secreto en el repositorio. Alternativa sin JS: tabla de ubicaciones
  con fuentes y una figura estática con atribución.
- Mapa integrado en el capítulo F00; no se crea un atlas independiente.

## Criterios de revisión

Disponibilidad y términos del proveedor de teselas; rendimiento en móvil.
