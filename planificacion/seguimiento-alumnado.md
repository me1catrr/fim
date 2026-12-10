# Seguimiento del alumnado: propuesta de diseño

| Campo | Valor |
|:--|:--|
| Estado | **Propuesta de la Coordinadora, pendiente de decisión del profesor** |
| Fecha | 2026-12-10 |
| Alcance | Documento de diseño. No implementa nada ni autoriza ninguna fase |
| Restricciones fijadas por el profesor | Sin servidor; entrega por el aula virtual; formato CSV o JSON; RGPD |

## 1. Qué se quiere resolver

El libro ya registra, en cada navegador, cómo le ha ido a cada estudiante en
las actividades de autocomprobación: `assets/js/ejercicios.js` guarda en
`localStorage` (prefijo `fim.ej.v1.`) un estado por actividad con
`intentos`, `resuelto`, `pistas`, `solucionVista`, `fijada`, `respuesta` y
`diagnostico`. Ese dato **no sale nunca del navegador**.

Hay dos preguntas abiertas:

1. ¿Conviene que el estudiante entregue **un fichero de resultados por
   sesión**?
2. ¿Sirven las cuestiones formativas al **profesorado**, y no solo al
   estudiante?

## 2. Recomendación

**Sí a las dos, con un fichero JSON por sesión, voluntario y sin nota**, que
el estudiante descarga desde el propio libro y sube a una tarea del aula
virtual. El profesor lo agrega en su equipo con un script local que produce
un CSV por pregunta. El libro sigue sin enviar nada a ningún sitio.

Motivos:

- **Encaja con la microevaluación vigente.** `AGENTS.md` fija intentos
  ilimitados, sin puntuaciones ni porcentajes. Si el fichero contara para la
  nota, el estudiante tendría motivo para no equivocarse, y se perdería lo que
  el fichero aporta: dónde se equivoca la clase.
- **Sí sirve al profesorado, de forma agregada.** Por pregunta: cuántos la
  resuelven al primer intento, cuántos piden pistas o ven la solución, y qué
  diagnóstico de error se repite (`unidades`, `signo`…). Con eso se elige qué
  reforzar en la «activación de conocimientos previos» de la sesión siguiente
  (10–15 min) y qué preguntas de defensa oral plantear.
- **Sin servidor y sin cuentas nuevas.** La identificación la pone el aula
  virtual al subir el fichero; el fichero no necesita nombre ni DNI.

## 3. Diseño propuesto

### 3.1 Exportación en el libro

- Al final de cada sesión (después de la autoevaluación), un botón
  **«Descargar mis resultados de la Sesión N»**.
- Lee de `localStorage` solo las claves `fim.ej.v1.f0N-*` de esa sesión y
  genera el fichero en el navegador (`Blob` + enlace de descarga). Nada se
  envía a la red.
- Sin JavaScript no hay botón; el texto explica que la entrega es voluntaria.
- Nombre del fichero: `fim-sesion-N-resultados.json`.

### 3.2 Formato (JSON, versión 1)

```json
{
  "formato": "fim.seguimiento.v1",
  "sesion": "F01",
  "exportado": "2026-12-11T18:05:00+01:00",
  "version_libro": "7263f49",
  "actividades": [
    {
      "id": "f01-d01",
      "resuelto": true,
      "intentos": 2,
      "pistas": 1,
      "solucion_vista": false,
      "ultimo_diagnostico": "unidades"
    }
  ]
}
```

- **Sin datos personales en el fichero.** Ni nombre, ni correo, ni grupo.
- **Por defecto no se incluye la `respuesta` escrita.** Basta con el
  diagnóstico, que ya resume el tipo de error. Incluirla es una de las
  decisiones abiertas (§5).
- Por qué JSON y no CSV para el estudiante: conserva tipos y versión del
  formato, y no depende del separador decimal ni de la configuración regional
  de la hoja de cálculo. El CSV aparece en el paso siguiente, donde sí es
  cómodo.

### 3.3 Agregación por el profesor

- Script local `scripts/agregar_seguimiento.py` (Python, como el resto de la
  infraestructura): lee la carpeta descargada del aula virtual y escribe
  `seguimiento-F0N.csv` con una fila por actividad: participantes, resueltas al
  primer intento, con pistas, con la solución vista y diagnóstico más
  frecuente.
- Entradas y salidas, **siempre en `privado/`** (ignorada por Git y fuera del
  render). Ni los ficheros del alumnado ni los agregados entran en el
  repositorio.
- Valida `formato` y descarta lo que no encaje, como ya hace
  `estadoDesdeJSON` con `localStorage`.
- El aula virtual ya relaciona cada entrega con su autor. El script no
  necesita leer nombres; si se quiere un seguimiento individual, se hace en el
  aula virtual, no en el CSV.

## 4. Protección de datos (RGPD)

- **Finalidad:** mejora docente de la asignatura. **Base:** la propia función
  docente de la universidad; al ser voluntario y sin nota, el estudiante decide
  si lo entrega.
- **Minimización:** el fichero no lleva identificadores; la identidad la
  gestiona el aula virtual institucional.
- **Ubicación:** aula virtual de la UCO y `privado/` del equipo del profesor.
  Nunca en el repositorio, en Pages, en iCloud ni en servicios de IA.
- **Conservación:** hasta el cierre de actas del curso; después se borran los
  ficheros individuales y se conservan solo los agregados por pregunta, sin
  identificar a nadie.
- **Información al alumnado:** un párrafo en F00 (Sesión 0) que explique qué
  contiene el fichero, para qué se usa, que es voluntario y que no cuenta para
  la nota.
- Conviene confirmar el texto informativo con el servicio de protección de
  datos de la UCO antes de usarlo.

## 5. Decisiones que tiene que tomar el profesor

1. **¿Voluntario y sin nota (recomendado) u obligatorio?** Si fuera
   obligatorio, habría que justificarlo en la guía docente y explicar cómo se
   evalúa sin romper el «sin penalización» de la microevaluación.
2. **¿Se incluye la respuesta escrita** de cada actividad, además del
   diagnóstico? Aporta detalle, pero es un dato más del estudiante.
3. **¿Individual o por grupo?** E00–E05 son en grupo, pero la
   autocomprobación es personal. Se propone individual.
4. **¿Solo JSON, o también un CSV para el estudiante?** Se propone solo JSON
   para el estudiante y CSV para el profesor.
5. **¿Desde qué sesión?** Lo más prudente: probarlo en una sesión antes de
   extenderlo.

## 6. Implementación, cuando se autorice

Cada paso, en su rama y con sus pruebas:

1. `assets/js/ejercicios-core.js`: función pura que construye el JSON a partir
   del almacén (tests con Node).
2. `assets/js/ejercicios.js` y `_extensions/fim/`: botón de descarga y texto
   sin JavaScript (tests DOM y `revisar_componentes.mjs`).
3. `scripts/agregar_seguimiento.py` con sus tests en `tests/`, con ficheros
   sintéticos.
4. Párrafo informativo en F00 (F00 está aprobado; el cambio necesita nueva
   aprobación del profesor).
5. Tarea en el aula virtual, que crea el profesor.
