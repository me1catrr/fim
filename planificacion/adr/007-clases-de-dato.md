# ADR-007 · Clasificación visible de cada dato

- **Estado:** Aceptada (2026-11-27).

## Contexto

El ejercicio vertebrador está **inspirado** en La Africana, pero no se dispone
de planos constructivos. Mezclar datos documentados, hipótesis docentes y
resultados numéricos sin distinguirlos induciría a error y podría atribuir a
una instalación real propiedades que no tiene.

## Decisión

Todo dato del libro, de la especificación del colector y de los conjuntos de
datos pertenece a una de estas clases, visible en el texto (distintivo
comprensible sin color) y en los metadatos:

| Clase | Significado |
|:--|:--|
| Documentado · La Africana | Publicado por una fuente fiable sobre la planta |
| Documentado · otras plantas | Publicado sobre otras plantas o colectores |
| Medido | Medición experimental con fuente y licencia |
| Resultado numérico | Obtenido con un modelo identificado (versión) |
| Geometría idealizada | Simplificación docente de una geometría real |
| Parámetro sintético | Valor elegido para el ejercicio, sin pretensión de realismo exacto |
| Hipótesis docente | Supuesto de modelización declarado explícitamente |

Aviso fijo del ejercicio: «Secuencia de modelos docentes idealizados; no es un
cálculo industrial certificado ni reproduce planos constructivos no
disponibles».

## Consecuencias

Las fichas de datos y la especificación del colector incluyen la clase, la
fuente y el estado de verificación de cada valor.
