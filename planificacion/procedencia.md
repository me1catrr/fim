# Registro de procedencia y estados de validación

Este registro es obligatorio para cualquier componente, texto, figura, dato o
fragmento de código **no creado desde cero en FIM**: material reutilizado de
otros proyectos del autor, recursos de terceros y contenidos generados con IA
que se incorporen al libro.

## 1. Registro de componentes reutilizados

| ID | Componente en FIM | Origen (repositorio) | Commit de origen | Archivo de origen | Licencia de origen | Acción | Modificaciones | Tests conservados | Fecha | Responsable |
|:--|:--|:--|:--|:--|:--|:--|:--|:--|:--|:--|
| — | *(sin entradas: en la Fase 0 no se ha copiado ningún componente)* | | | | | | | | | |

Reglas:

- **Acción:** `copiar` (cambios mínimos), `adaptar` (cambios relevantes) o
  `referencia` (solo inspiración, sin copia).
- Copiar requiere commit exacto (`git rev-parse HEAD` del origen) y conservar
  los avisos de licencia que exija el origen.
- Los tests asociados se copian junto con el componente y se registran.
- No se modifican los repositorios de origen.

## 2. Recursos de terceros (texto, figuras, datos, software)

| ID | Recurso | Autor / organismo | URL o DOI | Licencia | Uso en FIM | Atribución exigida | Estado de verificación |
|:--|:--|:--|:--|:--|:--|:--|:--|
| — | *(sin entradas)* | | | | | | |

Reglas:

- Las licencias propuestas para FIM (MIT para código, CC BY-SA 4.0 para
  contenido original) **no se aplican** a recursos de terceros, que conservan
  la suya.
- Código, texto, figuras y datos se revisan por separado.
- Ningún material de `privado/` (guías docentes, material del Bloque II de FIM, Máquinas) se
  reproduce en el repositorio; solo se resume o se enlaza a la fuente pública.

## 3. Estados de validación

Todo material docente (página, ejemplo, figura, interactivo, código, dato)
lleva un estado en sus metadatos o en este registro:

| Estado | Significado | Quién |
|:--|:--|:--|
| `borrador-ia` | Generado o asistido por IA; no revisado | Asistente |
| `revision-cientifica` | Hipótesis, formulación, unidades y signos comprobados | Revisor científico |
| `revision-computacional` | Código con tests verdes y contraste independiente | Revisor computacional |
| `revision-tecnologica` | Accesibilidad, navegador, rendimiento, mantenimiento | Revisor técnico |
| `aprobado-docente` | Aprobado por el profesor para su uso en clase | **Profesor responsable** |

Las cuatro revisiones son independientes. Ninguna revisión automática ni de un
asistente equivale a `aprobado-docente`.

## 4. Contenidos generados con IA

Todo contenido generado con IA es un borrador pendiente de revisión del
profesorado. Al incorporarlo se registra: herramienta, fecha, tarea
encomendada y revisión humana realizada.
